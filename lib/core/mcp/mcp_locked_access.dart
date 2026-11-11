/// What MCP agents may do while the app UI is PIN-locked.
///
/// Stored as two flags on `mcp_settings` (`allow_read_only_while_locked` and
/// `full_access_while_locked`) so existing installs keep their read-only
/// choice. Full access supersedes read-only: when it is on, the read-only
/// flag no longer matters.
enum McpLockedAccess {
  /// Every tool except `health` is denied while locked. The default.
  blocked,

  /// Only tools that never decrypt file content are served while locked.
  readOnly,

  /// Every tool is served while locked. The PIN lock covers the UI only;
  /// the vault keys stay in process memory so agents keep working.
  full;

  /// Stable name reported to agents by the `health` tool.
  String get wireName => switch (this) {
    McpLockedAccess.blocked => 'none',
    McpLockedAccess.readOnly => 'read_only',
    McpLockedAccess.full => 'full',
  };

  /// Resolve the stored flags into one mode. Full access wins over read-only.
  static McpLockedAccess fromFlags({
    required bool allowReadOnly,
    required bool fullAccess,
  }) {
    if (fullAccess) return McpLockedAccess.full;
    if (allowReadOnly) return McpLockedAccess.readOnly;
    return McpLockedAccess.blocked;
  }

  /// The read-only column value to persist for this mode.
  bool get allowReadOnlyFlag => this == McpLockedAccess.readOnly;

  /// The full-access column value to persist for this mode.
  bool get fullAccessFlag => this == McpLockedAccess.full;
}

/// Whether the session refresh timer should keep running while the app is
/// inactive or backgrounded (for example behind a locked Mac screen).
///
/// Normally refresh stops there and resumes on foreground. When the MCP
/// server is running and agents are allowed to keep working while locked,
/// stopping it would let the session expire under them, so every tool call
/// would start failing after a few hours away from the keyboard.
bool mcpKeepsSessionAlive({
  required bool serverRunning,
  required McpLockedAccess lockedAccess,
}) => serverRunning && lockedAccess != McpLockedAccess.blocked;
