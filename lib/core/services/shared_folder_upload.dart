import 'dart:typed_data';

import '../api/shares_client.dart';
import '../api/shares_models.dart';
import '../crypto/pem_key_type.dart';
import '../crypto/share_crypto.dart';
import '../utils/l10n_lookup.dart';
import '../../features/shares/services/folder_membership.dart';

/// Produces and POSTs the multi-key create for a file landing in a shared
/// folder. Given an already-encrypted file's key plus its metadata, it fetches
/// the destination folder's signed roster, verifies it, reconciles each
/// member's fingerprint (TOFU), wraps the file key once per member, signs the
/// `shared_folder_upload` audit event, and submits the body.
///
/// Mirrors `web/services/shares/editable.ts` (`uploadIntoSharedFolder`) so a
/// mobile-issued upload is indistinguishable from a web-issued one on the wire:
/// the server reconstructs the same `AuditEventSigInputV1` and re-derives every
/// per-member σ from the destination's existing rows, so the client supplies
/// only wrapped keys plus the single audit signature — never per-member
/// signatures.
///
/// The roster verification is the security boundary. A tampered member list
/// ([FolderMemberListInvalid]) or a changed fingerprint
/// ([FolderMemberFingerprintChanged]) is a hard stop: the exception propagates
/// and nothing is wrapped or uploaded. A `409 share_membership_changed` is the
/// one recoverable case — the roster raced a membership edit, so the fresh
/// roster from the conflict is re-verified, re-reconciled, re-wrapped, and
/// re-submitted exactly once; a second conflict propagates.
class SharedFolderUpload {
  SharedFolderUpload({
    required this.client,
    required this.folderMembership,
    required this.shareCrypto,
    required this.callerUserId,
    this.ownWrapPublicKey,
  });

  final SharesClient client;
  final FolderMembership folderMembership;
  final ShareCrypto shareCrypto;

  /// The caller's server-assigned UUID — the file's owner and the audit
  /// event's sender. Must be [activeServerUserIdProvider], never the local
  /// composite account id.
  final String callerUserId;

  /// Public key for the caller's own member wrap, derived from the unlocked
  /// private key. When null, the roster entry is used (tests). When set, a
  /// missing key fails the upload.
  final Future<String?> Function()? ownWrapPublicKey;

  /// Wrap [fileKey] for every current member of [folderId], sign the audit
  /// event, and create the file via `POST /api/storage/upload-multikey`.
  /// Returns the assigned `file_id` (always [newFileId], so the audit
  /// signature binds to it). The caller mints [newFileId] before encrypting so
  /// the same id seeds the chunk-upload pipeline.
  ///
  /// Throws [FolderMemberListInvalid] or [FolderMemberFingerprintChanged]
  /// without uploading; [ShareMembershipChangedError] only if the roster races
  /// a change twice in a row; any other error from the wrap/sign/POST chain
  /// propagates as-is.
  Future<String> uploadIntoSharedFolder({
    required String folderId,
    required String newFileId,
    required Uint8List fileKey,
    required String nameHash,
    required String encryptedName,
    required String mime,
    required int chunks,
    String? rosterFolderId,
    int? size,
    String? sha256,
    String? cipher,
    bool? editable,
    List<String>? searchTokensRoot,
    List<String>? searchTokensFile,
    List<String>? contentTokensRoot,
    List<String>? contentTokensFile,
    List<String>? digestTokensRoot,
    List<String>? digestTokensFile,
    String? encryptedThumbnail,
    int? fileModifiedAt,
  }) async {
    // The roster source and the target diverge for a create below the
    // share root: the root's signed list authorises the wraps while the
    // file still lands under its real parent.
    final rosterId = rosterFolderId ?? folderId;
    var roster = await _verifiedRoster(rosterId);

    Future<String> submit(FolderMembersResponse snapshot) async {
      final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final ownKey = await _callerWrapKey();
      final memberKeys = snapshot.members
          .map(
            (m) => MemberKey(
              userId: m.userId,
              encryptedKey: _wrapMember(m, fileKey, ownKey),
              isOwnerOfFile: m.userId == callerUserId,
            ),
          )
          .toList();

      final eventSignature = shareCrypto.signAuditEvent(
        AuditEventSigInput(
          senderId: callerUserId,
          recipientId: null,
          fileId: newFileId,
          action: AuditEventAction.sharedFolderUpload,
          shareRoleBefore: null,
          shareRoleAfter: null,
          timestamp: timestamp,
        ),
      );

      final body = <String, dynamic>{
        'new_file_id': newFileId,
        'parent_file_id': folderId,
        'name_hash': nameHash,
        'encrypted_name': encryptedName,
        'encrypted_thumbnail': ?encryptedThumbnail,
        'mime': mime,
        'size': ?size,
        'chunks': chunks,
        'sha256': ?sha256,
        'cipher': ?cipher,
        'editable': ?editable,
        'file_modified_at': ?fileModifiedAt,
        'search_tokens_root': ?searchTokensRoot,
        'search_tokens_file': ?searchTokensFile,
        'content_tokens_root': ?contentTokensRoot,
        'content_tokens_file': ?contentTokensFile,
        'digest_tokens_root': ?digestTokensRoot,
        'digest_tokens_file': ?digestTokensFile,
        'member_keys': memberKeys.map((k) => k.toJson()).toList(),
        'members_list_snapshot': MembersListSnapshot(
          membersSignedAt: snapshot.membersSignedAt,
          membersListSignature: snapshot.membersListSignature,
        ).toJson(),
        'event_signature': eventSignature,
        'timestamp': timestamp,
      };

      return client.uploadMultikey(body);
    }

    try {
      return await submit(roster);
    } on ShareMembershipChangedError {
      // The 409 payload carries the target's roster, which below a share
      // root has no signature to verify — refetch from the roster source
      // instead of trusting it.
      roster = await _verifiedRoster(rosterId);
      return submit(roster);
    }
  }

  Future<String?> _callerWrapKey() async {
    final resolve = ownWrapPublicKey;
    if (resolve == null) return null;
    final key = await resolve();
    if (key == null || key.isEmpty) {
      throw Exception(ambientL10n.filesPublicKeyUnavailable);
    }
    return key;
  }

  /// The caller's own slot uses [ownKey] when the upload was given one.
  /// Everyone else keeps the roster key.
  String _wrapMember(FolderMember m, Uint8List fileKey, String? ownKey) {
    if (m.userId == callerUserId && ownKey != null) {
      if (pemIsCurve(ownKey)) {
        return shareCrypto.wrapForRecipient(
          fileKey: fileKey,
          recipientPubkey: ownKey,
          recipientKeyType: 'curve25519',
          recipientWrappingPubkey: ownKey,
        );
      }
      return shareCrypto.wrapForRecipient(
        fileKey: fileKey,
        recipientPubkey: ownKey,
        recipientKeyType: 'rsa',
      );
    }
    return shareCrypto.wrapForRecipient(
      fileKey: fileKey,
      recipientPubkey: m.pubkey,
      recipientKeyType: m.keyType,
      recipientWrappingPubkey: m.wrappingPubkey,
    );
  }

  Future<FolderMembersResponse> _verifiedRoster(String rosterFolderId) =>
      fetchVerifiedRoster(
        fetch: client.getFolderMembers,
        membership: folderMembership,
        rosterFolderId: rosterFolderId,
      );
}
