// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get accountActiveTransfers => '有传输正在进行';

  @override
  String get accountAdminHeader => '管理';

  @override
  String get accountAdminPanel => '管理面板';

  @override
  String get accountAdminPanelSubtitle => '用户、邀请和设置';

  @override
  String get accountAiAccessMacosOnly =>
      '通过 MCP 的 AI 访问仅在 Hoodik 的 macOS 版本中可用。';

  @override
  String get accountAiAccessSubtitle => '供 AI 代理使用的 MCP 服务器';

  @override
  String get accountAiAccessTitle => 'AI 访问';

  @override
  String get accountAllAccountsHeader => '所有账户';

  @override
  String get accountAppearance => '外观';

  @override
  String get accountAppearanceSubtitle => '浅色、深色或跟随系统';

  @override
  String get accountAuditAllStatuses => '所有状态';

  @override
  String get accountAuditAllTools => '所有工具';

  @override
  String get accountAuditClearConfirmBody => '这会永久删除所有已记录的工具调用。您的文件不受影响。';

  @override
  String get accountAuditClearConfirmTitle => '清除审计日志？';

  @override
  String get accountAuditClearLog => '清除日志';

  @override
  String get accountAuditCleared => '审计日志已清除';

  @override
  String get accountAuditDuration => '耗时';

  @override
  String get accountAuditEmptyBody => '每次 AI 工具调用都会记录在这里。启用 AI 访问并连接代理后即可查看活动。';

  @override
  String get accountAuditEmptyTitle => '还没有审计记录';

  @override
  String get accountAuditError => '错误';

  @override
  String get accountAuditFilterByStatus => '按状态筛选';

  @override
  String get accountAuditFilterByTool => '按工具筛选';

  @override
  String accountAuditLoadFailed(String error) {
    return '加载失败：$error';
  }

  @override
  String get accountAuditLogTitle => '审计日志';

  @override
  String accountAuditMilliseconds(int ms) {
    return '$ms 毫秒';
  }

  @override
  String get accountAuditNoParams => '（无参数）';

  @override
  String get accountAuditParamsHash => '参数哈希';

  @override
  String get accountAuditSession => '会话';

  @override
  String get accountAuditStatus => '状态';

  @override
  String get accountAuditStatusDenied => '已拒绝';

  @override
  String get accountAuditStatusOk => '成功';

  @override
  String get accountAuditTimestamp => '时间';

  @override
  String get accountClear => '清除';

  @override
  String get accountDefaultLanding => '默认起始页';

  @override
  String get accountDefaultLandingSubtitle => '应用打开时显示的标签页';

  @override
  String get accountDiagnosticsExportLogs => '导出日志';

  @override
  String get accountDiagnosticsLogsInfo =>
      '日志可能包含文件名和服务器地址，方便您辨认每一行对应的内容。日志绝不包含文件内容、密码或加密密钥。您可以查看每一行，并在发送前删除任何内容。';

  @override
  String get accountDiagnosticsNoTelemetryBody =>
      'Hoodik 不使用 Sentry、崩溃报告工具或任何第三方分析服务。唯一离开您设备的数据，是加密文件同步所必需的数据。';

  @override
  String get accountDiagnosticsNoTracking => '我们不会追踪您设备的任何信息。';

  @override
  String get accountDiagnosticsStep1 => '完全关闭 Hoodik。';

  @override
  String get accountDiagnosticsStep2 => '重新打开它。';

  @override
  String get accountDiagnosticsStep3 => '尝试重现该问题。';

  @override
  String get accountDiagnosticsStep4 => '回到这里，点击下方的“导出日志”。';

  @override
  String get accountDiagnosticsSubtitle => '发送问题报告——无遥测';

  @override
  String get accountDiagnosticsTellUsBody =>
      '这意味着出现问题时，除非您告诉我们，否则我们无从得知。以下是最有效的反馈方式：';

  @override
  String get accountDiagnosticsTitle => '隐私与诊断';

  @override
  String get accountDisable => '停用';

  @override
  String get accountEnable => '启用';

  @override
  String get accountEnabled => '已启用';

  @override
  String get accountEnterPinBody => '输入 PIN 码以启用生物识别解锁。';

  @override
  String get accountEnterPinTitle => '输入 PIN 码';

  @override
  String get accountIncorrectPin => 'PIN 码错误';

  @override
  String get accountLegalHeader => '法律信息';

  @override
  String get accountLogsClearAll => '全部清除';

  @override
  String get accountLogsCopied => '日志已复制到剪贴板';

  @override
  String get accountLogsCopyToClipboard => '复制到剪贴板';

  @override
  String get accountLogsCurrentSession => '当前会话';

  @override
  String get accountLogsEmptyBody => '关闭应用，重新打开，重现问题，然后回到这里再试一次。';

  @override
  String get accountLogsEmptyTitle => '没有可查看的日志。';

  @override
  String accountLogsLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行',
    );
    return '$_temp0';
  }

  @override
  String get accountLogsPastDays => '过去 3 天';

  @override
  String get accountLogsReviewTitle => '查看日志';

  @override
  String accountLogsSendViaEmail(String email) {
    return '通过邮件发送（$email）';
  }

  @override
  String get accountLogsShareFailed => '分享失败——请改用“复制到剪贴板”';

  @override
  String get accountManageAccounts => '管理账户';

  @override
  String get accountManageAccountsSubtitle => '添加或切换账户';

  @override
  String get accountMcpActivityHeader => '活动';

  @override
  String get accountMcpBearerToken => 'Bearer 令牌';

  @override
  String get accountMcpBurstCapacity => '突发容量';

  @override
  String get accountMcpClearAuditLog => '清除审计日志';

  @override
  String get accountMcpClearAuditLogSubtitle => '删除所有已记录的工具调用';

  @override
  String get accountMcpConfigCopied => '配置已复制到剪贴板';

  @override
  String get accountMcpConfigFootnote =>
      '将此 JSON 复制到 Claude Desktop 或 Claude Code 的 MCP 服务器配置中。';

  @override
  String get accountMcpConfigurationHeader => '配置';

  @override
  String get accountMcpConnectClientSubtitle =>
      '为 Claude Desktop、Cursor 等提供引导式设置';

  @override
  String get accountMcpConnectClientTitle => '连接 AI 客户端';

  @override
  String get accountMcpConnectionHeader => '连接';

  @override
  String get accountMcpCopyConfig => '复制配置';

  @override
  String get accountMcpDisabled => '已停用';

  @override
  String get accountMcpEnable => '启用 AI 访问';

  @override
  String get accountMcpEnableFootnote =>
      '启用后，Claude Desktop 和 Claude Code 等 AI 代理可以通过本地端点访问您的加密文件。';

  @override
  String get accountMcpEndpoint => '端点';

  @override
  String accountMcpLastAgentCall(String time) {
    return '最近一次代理调用：$time';
  }

  @override
  String get accountMcpLockedAccessBlocked => '暂停代理';

  @override
  String get accountMcpLockedAccessBlockedHint => 'PIN 锁定期间暂停所有代理访问';

  @override
  String get accountMcpLockedAccessFull => '保持 MCP 解锁';

  @override
  String get accountMcpLockedAccessFullHint => 'PIN 锁定期间代理仍拥有完整访问权限，包括写入';

  @override
  String get accountMcpLockedAccessReadOnly => '只读';

  @override
  String get accountMcpLockedAccessReadOnlyHint => 'PIN 锁定期间代理可以列出和搜索文件';

  @override
  String get accountMcpLockedAccessTitle => 'Hoodik 锁定时';

  @override
  String get accountMcpLockedFootnote =>
      '应用被 PIN 锁定时，解密文件内容需要您先解锁。只读访问仅暴露服务器本就知道的加密元数据。';

  @override
  String get accountMcpLockedFullWarning =>
      '“保持 MCP 解锁”只会锁定应用窗口。您的保险库密钥仍保留在内存中，因此任何持有令牌的代理都可以读取和修改您的文件，直到您退出 Hoodik 或关闭此选项。';

  @override
  String get accountMcpNoAgentActivity => '还没有代理活动';

  @override
  String get accountMcpNotRunning => '未运行';

  @override
  String get accountMcpOffSubtitle => '开启 AI 访问以启动本地 MCP 服务器。';

  @override
  String accountMcpPausedSubtitle(int port) {
    return '端口 $port 已保留 • 重启后恢复';
  }

  @override
  String accountMcpPerSecondOption(int value) {
    return '每秒 $value 次';
  }

  @override
  String get accountMcpPort => '端口';

  @override
  String get accountMcpPortRange => '端口必须在 1024 到 65535 之间';

  @override
  String accountMcpPortUpdated(int port) {
    return '端口已更新为 $port';
  }

  @override
  String get accountMcpQuickActionsHeader => '快捷操作';

  @override
  String get accountMcpRateLimitFootnote =>
      '令牌桶会对每个 AI 会话进行限流。突发容量是指在令牌桶按设定速率开始补充之前，允许连续发出的请求数。';

  @override
  String get accountMcpRateLimitHeader => '速率限制';

  @override
  String get accountMcpRegenerate => '重新生成';

  @override
  String get accountMcpRequestsPerSecond => '每秒请求数';

  @override
  String accountMcpRetentionDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
    );
    return '$_temp0';
  }

  @override
  String get accountMcpRetentionForever => '永久';

  @override
  String get accountMcpRetentionHeader => '审计保留期限';

  @override
  String get accountMcpRetentionOneYear => '1 年';

  @override
  String get accountMcpRetentionTitle => '记录保留时长';

  @override
  String get accountMcpRotateToken => '轮换 Bearer 令牌';

  @override
  String get accountMcpRotateTokenSubtitle => '使所有已配置的 AI 客户端失效';

  @override
  String accountMcpRunningOnPort(int port) {
    return '正在端口 $port 上运行';
  }

  @override
  String get accountMcpSecurityHeader => '安全';

  @override
  String get accountMcpServerHeader => 'MCP 服务器';

  @override
  String get accountMcpStarting => '正在启动……';

  @override
  String get accountMcpStatusOff => '关闭';

  @override
  String get accountMcpStatusPaused => '已暂停';

  @override
  String get accountMcpStatusRunning => '运行中';

  @override
  String get accountMcpStopServer => '停止服务器';

  @override
  String get accountMcpStopServerSubtitle => '关闭本地 MCP 端口';

  @override
  String get accountMcpTokenCopied => '令牌已复制到剪贴板';

  @override
  String get accountMcpTokenRegenerated => '令牌已重新生成';

  @override
  String get accountMcpToolsNoParams => '无参数';

  @override
  String get accountMcpToolsRawSchema => '原始 schema';

  @override
  String get accountMcpToolsRequired => '必填';

  @override
  String get accountMcpToolsSubtitle => '已连接的代理可以调用的工具';

  @override
  String get accountMcpToolsTitle => '代理工具';

  @override
  String get accountMcpUnavailable => 'MCP 服务器不可用。请在 macOS 上登录后继续。';

  @override
  String get accountMcpViewAuditLog => '查看审计日志';

  @override
  String get accountMcpViewAuditLogSubtitle => '查看每一次 AI 工具调用';

  @override
  String get accountMcpWizardMacosOnly => '连接向导仅在 Hoodik 的 macOS 版本中可用。';

  @override
  String get accountNotConfigured => '未配置';

  @override
  String get accountNotSignedIn => '未登录';

  @override
  String accountOfflineCacheStats(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个文件',
    );
    return '$_temp0 · $size';
  }

  @override
  String get accountOfflineCacheTitle => '离线缓存';

  @override
  String accountOfflineCacheOfLimit(String used, String limit) {
    return '已用 $used，上限 $limit';
  }

  @override
  String accountOfflineCacheUnlimited(String used) {
    return '$used · 无限制';
  }

  @override
  String get accountCacheLimitTitle => '缓存上限';

  @override
  String get accountCacheLimit2Gb => '2 GB';

  @override
  String get accountCacheLimit8Gb => '8 GB';

  @override
  String get accountCacheLimit32Gb => '32 GB';

  @override
  String get accountCacheLimitUnlimited => '无限制';

  @override
  String get accountOfflineClearBody => '这会从此设备上删除所有文件的离线副本。服务器上的文件不受影响。';

  @override
  String get accountOfflineClearTitle => '清除离线缓存';

  @override
  String get accountOfflineCleared => '离线缓存已清除';

  @override
  String get accountOfflineNoFiles => '没有缓存的文件';

  @override
  String get accountOpenSourceLicenses => '开源许可证';

  @override
  String get accountPasscodeLock => '密码锁';

  @override
  String get accountPinLabel => 'PIN 码';

  @override
  String get accountPrivacyPolicy => '隐私政策';

  @override
  String get accountRecoveryHide => '隐藏';

  @override
  String get accountRecoveryKeyBody =>
      '如果您忘记密码，可以用这组凭据找回账户。请将它保存在安全且私密的地方——任何拿到它的人都能以您的身份登录。使用时，请在登录界面选择“使用密钥登录”。';

  @override
  String get accountRecoveryKeyCopied => '恢复密钥已复制';

  @override
  String get accountRecoveryKeyLocked => '您的密钥当前未解锁。请使用密码登录以导出恢复密钥。';

  @override
  String get accountRecoveryKeySubtitle => '备份您的登录密钥';

  @override
  String get accountRecoveryKeyTitle => '恢复密钥';

  @override
  String get accountRecoveryReveal => '显示';

  @override
  String get accountRemovePasscodeBody => '这会移除 PIN 锁屏。下次您需要使用密码登录。';

  @override
  String get accountRemovePasscodeTitle => '移除密码';

  @override
  String get accountSetUp => '设置';

  @override
  String get accountSetUpPinFirst => '请先设置 PIN 码';

  @override
  String get accountSettingsHeader => '设置';

  @override
  String get accountSharingDisabledMsg => '您将不再收到共享邮件。';

  @override
  String get accountSharingEmailToggle => '有文件与我共享时给我发邮件';

  @override
  String get accountSharingEmailsOff => '共享邮件通知已关闭。';

  @override
  String get accountSharingEmailsOn => '共享邮件通知已开启。';

  @override
  String get accountSharingEnabledMsg => '当有人与您共享文件时，您会收到邮件通知。';

  @override
  String get accountSharingHeader => '共享';

  @override
  String get accountSharingUpdateFailed => '无法更新共享通知。';

  @override
  String get accountSignOut => '退出登录';

  @override
  String get accountSignOutConfirm => '确定要退出登录吗？';

  @override
  String accountStorageQuota(String size) {
    return '配额：$size';
  }

  @override
  String get accountStorageTitle => '存储';

  @override
  String get accountStorageUnlimited => '无限制';

  @override
  String accountStorageUsed(Object used) {
    return '已使用 $used';
  }

  @override
  String accountStorageUsedOfTotal(Object used, Object total) {
    return '已使用 $used，共 $total';
  }

  @override
  String get accountTermsOfService => '服务条款';

  @override
  String get accountTitle => '账户';

  @override
  String get accountWizardCallingInitialize => '正在调用 initialize……';

  @override
  String accountWizardCapabilitiesList(String list) {
    return '功能：$list';
  }

  @override
  String get accountWizardCapabilitiesNone => '功能：未声明任何功能';

  @override
  String get accountWizardConnected => '已连接';

  @override
  String get accountWizardConnectionFailed => '连接失败。请检查服务器和令牌。';

  @override
  String get accountWizardCopyToClipboard => '复制到剪贴板';

  @override
  String get accountWizardCopyToken => '复制令牌';

  @override
  String get accountWizardEnableHint => '启用后才会绑定本地端口。';

  @override
  String get accountWizardFailed => '失败';

  @override
  String get accountWizardFinish => '完成';

  @override
  String get accountWizardHideToken => '隐藏令牌';

  @override
  String get accountWizardNext => '下一步';

  @override
  String get accountWizardNoToken => '（无令牌）';

  @override
  String get accountWizardOpenFolder => '打开配置文件夹';

  @override
  String accountWizardProtocol(String version) {
    return '协议 $version';
  }

  @override
  String get accountWizardReadyBody => '点击“运行测试”，对本地服务器调用 initialize。';

  @override
  String get accountWizardReadyTitle => '准备测试';

  @override
  String get accountWizardRegenerateConfirmBody =>
      '这会使现有的代理会话失效。您需要将新令牌粘贴到所有已配置的 AI 客户端中。';

  @override
  String get accountWizardRegenerateConfirmTitle => '重新生成 Bearer 令牌？';

  @override
  String get accountWizardRunTest => '运行测试';

  @override
  String accountWizardServerName(String name) {
    return '服务器 $name';
  }

  @override
  String get accountWizardShowToken => '显示令牌';

  @override
  String get accountWizardStep1Subtitle =>
      '本地 MCP 服务器必须先运行，我们才能将凭据交给您的 AI 客户端。';

  @override
  String get accountWizardStep1Title => '第 1 步，共 4 步：启动 MCP 服务器';

  @override
  String get accountWizardStep2Subtitle =>
      '您的 AI 客户端使用此令牌验证每一次 MCP 调用。请像对待密码一样保管它。';

  @override
  String get accountWizardStep2Title => '第 2 步，共 4 步：查看 Bearer 令牌';

  @override
  String get accountWizardStep3Title => '第 3 步，共 4 步：复制到您的 AI 客户端';

  @override
  String get accountWizardStep4Subtitle =>
      '我们将通过本地 MCP 套接字调用 initialize，并向您展示 AI 客户端将看到的具体内容。';

  @override
  String get accountWizardStep4Title => '第 4 步，共 4 步：验证握手';

  @override
  String get accountWizardTesting => '正在测试';

  @override
  String get accountWizardTryAgain => '重试';

  @override
  String adminActionFailed(String error) {
    return '失败：$error';
  }

  @override
  String get adminActionsHeader => '操作';

  @override
  String get adminAdminRole => '管理员角色';

  @override
  String get adminAllowRegistration => '允许注册';

  @override
  String get adminAllowRegistrationSubtitle => '允许新用户无需邀请即可注册';

  @override
  String get adminBadgeAdmin => '管理员';

  @override
  String get adminCopied => '已复制';

  @override
  String get adminDefaultQuotaGbLabel => '默认配额（GB）';

  @override
  String get adminDefaultQuotaHeader => '默认配额';

  @override
  String get adminDeleteUser => '删除用户';

  @override
  String adminDeleteUserBody(String email) {
    return '永久删除 $email 及其所有文件？此操作无法撤销。';
  }

  @override
  String get adminDeleteUserSubtitle => '永久删除用户及其所有数据';

  @override
  String get adminDisable => '停用';

  @override
  String get adminDisableTfa => '停用双重验证';

  @override
  String adminDisableTfaBody(String email) {
    return '这会移除 $email 的双重验证。对方需要自行重新启用。';
  }

  @override
  String get adminDisableTfaTitle => '停用双重验证';

  @override
  String get adminDisabled => '已停用';

  @override
  String get adminEditRoleQuotaTooltip => '编辑角色和配额';

  @override
  String get adminEditUserTitle => '编辑用户';

  @override
  String get adminEmailHeader => '邮件';

  @override
  String get adminEmailLabel => '电子邮箱';

  @override
  String adminEmailTestFailed(String error) {
    return '邮件测试失败：$error';
  }

  @override
  String get adminEmailVerifiedLabel => '邮箱已验证';

  @override
  String get adminEnabled => '已启用';

  @override
  String get adminEnforceEmailVerification => '强制验证电子邮箱';

  @override
  String get adminEnforceEmailVerificationSubtitle => '要求用户验证邮箱后才能登录';

  @override
  String get adminExpire => '设为过期';

  @override
  String adminExpireInvitationBody(String email) {
    return '使 $email 的邀请过期？对方将无法再用它注册。';
  }

  @override
  String get adminExpireInvitationTitle => '使邀请过期';

  @override
  String adminFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个文件',
    );
    return '$_temp0';
  }

  @override
  String adminInvitationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个邀请',
    );
    return '$_temp0';
  }

  @override
  String adminInvitationSent(String email) {
    return '邀请已发送至 $email';
  }

  @override
  String get adminInvite => '邀请';

  @override
  String get adminKillAll => '全部终止';

  @override
  String get adminKillAllSessions => '终止所有会话';

  @override
  String adminKillAllSessionsBody(String email) {
    return '这会让 $email 在所有设备上退出登录。';
  }

  @override
  String adminLastActive(String time) {
    return '活跃于 $time';
  }

  @override
  String get adminNoActiveSessions => '没有活跃会话';

  @override
  String get adminNoFiles => '没有文件';

  @override
  String get adminNoFilesSubtitle => '此用户尚未上传任何文件';

  @override
  String get adminNoInvitations => '还没有邀请';

  @override
  String get adminNoUsersFound => '未找到用户';

  @override
  String get adminNotVerified => '未验证';

  @override
  String adminPaginationRange(int start, int end, int total) {
    return '第 $start–$end 条，共 $total 条';
  }

  @override
  String get adminPanelTitle => '管理面板';

  @override
  String get adminQuotaDefaultHint => '留空则使用默认值';

  @override
  String get adminQuotaGbLabel => '配额（GB）';

  @override
  String get adminQuotaLabel => '配额';

  @override
  String get adminQuotaUnlimitedHint => '留空则不限制';

  @override
  String get adminRegisteredLabel => '注册时间';

  @override
  String get adminRegistrationHeader => '用户注册';

  @override
  String get adminRoleAdmin => '管理员';

  @override
  String get adminRoleLabel => '角色';

  @override
  String get adminRoleUser => '用户';

  @override
  String get adminSaveSettings => '保存设置';

  @override
  String get adminSearchUsersHint => '搜索用户……';

  @override
  String get adminSendInvitationTitle => '发送邀请';

  @override
  String get adminSendTest => '发送测试';

  @override
  String adminSessionsHeader(int count) {
    return '会话（$count）';
  }

  @override
  String get adminSettingsLoadFailed => '无法加载设置';

  @override
  String get adminSettingsSaved => '设置已保存';

  @override
  String get adminSharingHeader => '共享';

  @override
  String get adminSharingSubtitle => '关闭后，“共享”操作会在所有地方消失，共享接口也会停止响应。已有的共享会保留。';

  @override
  String get adminSharingToggle => '账户间共享';

  @override
  String get adminStatusExpired => '已过期';

  @override
  String get adminStatusPending => '待接受';

  @override
  String get adminStatusRedeemed => '已使用';

  @override
  String adminStorageHeader(String size, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个文件',
    );
    return '存储（$size · $_temp0）';
  }

  @override
  String get adminTabInvitations => '邀请';

  @override
  String get adminTabSettings => '设置';

  @override
  String get adminTabUsers => '用户';

  @override
  String get adminTestEmailSubtitle => '发送测试邮件以验证 SMTP';

  @override
  String get adminTestEmailTitle => '测试邮件配置';

  @override
  String get adminTotalSize => '总大小';

  @override
  String get adminTwoFactorLabel => '双重验证';

  @override
  String get adminUnlimited => '无限制';

  @override
  String get adminUserDeleted => '用户已删除';

  @override
  String get adminUserInfoHeader => '用户信息';

  @override
  String get adminUserUpdated => '用户已更新';

  @override
  String get authAddAnotherAccount => '添加其他账户';

  @override
  String get authAddNewServer => '添加新服务器';

  @override
  String get authAddServer => '添加服务器';

  @override
  String get authBiometricFailed => '生物识别失败';

  @override
  String get authBiometricFailedUsePin => '生物识别失败——请使用 PIN 码';

  @override
  String get authBiometricLockedOut => '尝试次数过多——请 30 秒后重试，或使用 PIN 码';

  @override
  String get authBiometricNotConfigured => '此版本未配置生物识别——请使用 PIN 码';

  @override
  String get authBiometricNotEnrolled => '此设备未录入生物识别信息——请使用 PIN 码';

  @override
  String get authBiometricPermanentlyLockedOut => '生物识别已锁定——请先解锁设备，然后重试';

  @override
  String get authBiometricPinNotFound => '找不到生物识别 PIN 码';

  @override
  String get authCheckEmailBody => '您的账户已创建。请验证电子邮箱，然后登录以解锁加密。';

  @override
  String get authCheckEmailTitle => '请查收邮件';

  @override
  String get authConfirmPasswordLabel => '确认密码';

  @override
  String get authConfirmPinLabel => '确认 PIN 码';

  @override
  String get authConnectToServer => '连接到服务器';

  @override
  String authConnectionFailed(String error) {
    return '连接失败：$error';
  }

  @override
  String get authCreateAccount => '创建账户';

  @override
  String get authCreateAnAccount => '创建账户';

  @override
  String get authCreatePasscode => '创建密码';

  @override
  String authDeleteServerConfirm(String name) {
    return '移除“$name”及其所有账户？';
  }

  @override
  String get authDeleteServerTitle => '删除服务器';

  @override
  String get authEmailLabel => '电子邮箱';

  @override
  String get authEmailPasswordRequired => '请填写电子邮箱和密码';

  @override
  String get authEnterPasscode => '输入密码';

  @override
  String get authEnterPinPrompt => '请输入您的 PIN 码';

  @override
  String get authEnterTfaCode => '请输入您的双重验证码';

  @override
  String get authExistingAccounts => '已有账户';

  @override
  String get authForget => '忘记';

  @override
  String authForgetAccountConfirm(String email) {
    return '这会从此设备上移除账户“$email”。该账户的所有离线文件都将被删除。之后您可以重新登录。';
  }

  @override
  String get authForgetAccountTitle => '忘记账户';

  @override
  String get authForgetThisAccount => '忘记此账户';

  @override
  String get authGetMyRecoveryKey => '获取我的恢复密钥';

  @override
  String get authInvalidCredentials => '电子邮箱或密码错误';

  @override
  String get authInvalidTfaCode => '双重验证码无效';

  @override
  String get authKeyLoginIntro => '粘贴您在设置账户时保存的恢复密钥。它不会离开此设备——仅用于签署登录挑战。';

  @override
  String get authKeyLoginInvalidKey => '这不是有效的私钥';

  @override
  String get authKeyLoginNoAccount => '服务器接受了该密钥，但没有返回账户';

  @override
  String get authKeyLoginNoIdentityKey => '此恢复密钥不包含可用的身份密钥';

  @override
  String get authKeyLoginSelfCheckFailed => '此恢复密钥未通过自检';

  @override
  String get authKeyLoginSessionFailed => '已登录，但无法建立会话';

  @override
  String get authKeyLoginTitle => '使用密钥登录';

  @override
  String get authKeyLoginUnrecognizedKey => '服务器无法识别此密钥';

  @override
  String authLastUsed(String time) {
    return '上次使用于 $time';
  }

  @override
  String get authLater => '稍后';

  @override
  String get authLearnMore => '了解更多';

  @override
  String get authLegacyPasswordBody =>
      '此服务器要求使用旧的登录方式，该方式会将您的密码发送到服务器。仅当此账户是在 Hoodik 2.0 之前创建时才继续。';

  @override
  String get authLegacyPasswordContinue => '继续';

  @override
  String get authLegacyPasswordTitle => '旧版登录方式';

  @override
  String get authLogIn => '登录';

  @override
  String get authLogInWithKey => '使用密钥登录';

  @override
  String get authLogInWithPassword => '使用电子邮箱和密码登录';

  @override
  String get authManageAccounts => '管理账户';

  @override
  String get authMigrationNoticeBody =>
      '您的文件现在受到升级后的加密保护，登录时密码不会离开此设备。\n\n由于此次升级为您的账户创建了新密钥，请重新保存一份恢复密钥——如果忘记密码，它是找回账户的唯一途径。您随时可以在“账户 → 恢复密钥”中找到它。';

  @override
  String get authMigrationNoticeTitle => '您的账户安全性已升级';

  @override
  String get authNeedServerBody => '免费自行部署，或获取托管实例。';

  @override
  String get authNeedServerTitle => '需要服务器？';

  @override
  String get authNeverUsed => '从未使用';

  @override
  String get authNoAccountFound => '未找到账户';

  @override
  String get authNoActiveAccountOrKey => '没有可用的活动账户或私钥';

  @override
  String get authNoServerSelected => '未选择服务器';

  @override
  String get authOpaqueLoginRefused => '此账户使用安全登录，但服务器要求发送您的密码。登录已中止。';

  @override
  String get authPasswordLabel => '密码';

  @override
  String get authPasswordsDoNotMatch => '两次输入的密码不一致';

  @override
  String get authPasteRecoveryKeyFirst => '请先粘贴您的恢复密钥';

  @override
  String get authPinLabel => 'PIN 码';

  @override
  String get authPinPlaceholder => '至少 4 个字符';

  @override
  String authPinSetupFailed(String error) {
    return '设置 PIN 码失败：$error';
  }

  @override
  String get authPinTooShort => 'PIN 码至少需要 4 个字符';

  @override
  String get authPinsDoNotMatch => '两次输入的 PIN 码不一致';

  @override
  String get authRecoveryKeyEmpty => '恢复密钥为空';

  @override
  String get authRecoveryKeyLabel => '恢复密钥';

  @override
  String get authRecoveryKeyMissingKeys => '恢复密钥缺少身份密钥或包装密钥';

  @override
  String get authRecoveryKeyUnrecognized => '这看起来不是 Hoodik 恢复密钥';

  @override
  String authRegistrationFailed(String error) {
    return '注册失败：$error';
  }

  @override
  String get authRegistrationNotAllowed => '此电子邮箱不允许注册';

  @override
  String get authSavedServers => '已保存的服务器';

  @override
  String get authSecureSignInUnsupported => '此服务器不支持安全登录。请更新服务器后重试。';

  @override
  String get authServerTooOldForRegister =>
      '此服务器版本过旧，无法从此应用创建账户。请更新服务器，或登录已有账户。';

  @override
  String get authServerUrlLabel => '服务器地址';

  @override
  String get authServerUrlRequired => '请输入服务器地址';

  @override
  String get authSetPin => '设置 PIN 码';

  @override
  String get authSetupPinIntro => '设置 PIN 码，下次无需输入密码即可快速解锁账户。';

  @override
  String get authSignIn => '登录';

  @override
  String get authSignInDifferentAccount => '使用其他账户登录';

  @override
  String get authSignInToContinue => '请登录后继续。';

  @override
  String get authSignInToUnlockEncryption => '请使用密码登录以解锁加密。';

  @override
  String get authSkip => '跳过';

  @override
  String get authSwitchAccount => '切换账户';

  @override
  String get authTagline => '端到端加密云存储';

  @override
  String get authTfaCodeLabel => '双重验证码';

  @override
  String get authTfaRequired => '需要双重验证码';

  @override
  String get authUnknownServer => '未知服务器';

  @override
  String get authUnlock => '解锁';

  @override
  String get authUnlockHoodik => '解锁 Hoodik';

  @override
  String get authValidationError => '验证错误——请检查您的输入';

  @override
  String get authWrongPin => 'PIN 码错误';

  @override
  String get authWrongPinOrAuthFailed => 'PIN 码错误或身份验证失败';

  @override
  String get authWrongPinOrVerifyFailed => 'PIN 码错误或验证失败';

  @override
  String get commonAdd => '添加';

  @override
  String get commonCancel => '取消';

  @override
  String get commonClose => '关闭';

  @override
  String get commonConfirm => '确认';

  @override
  String get commonCopy => '复制';

  @override
  String get commonCreate => '创建';

  @override
  String get commonDelete => '删除';

  @override
  String get commonDone => '完成';

  @override
  String get commonDownload => '下载';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonLoading => '正在加载……';

  @override
  String get commonMove => '移动';

  @override
  String get commonNever => '从不';

  @override
  String get commonNo => '否';

  @override
  String get commonOk => '确定';

  @override
  String get commonOpen => '打开';

  @override
  String get commonRemove => '移除';

  @override
  String get commonRename => '重命名';

  @override
  String get commonRetry => '重试';

  @override
  String get commonSave => '保存';

  @override
  String get commonSend => '发送';

  @override
  String get commonShare => '共享';

  @override
  String get commonUnknown => '未知';

  @override
  String get commonUpload => '上传';

  @override
  String get commonYes => '是';

  @override
  String get errorNoConnection => '无网络连接。请检查网络后重试。';

  @override
  String get errorNotAuthorized => '您无权执行此操作。请尝试重新登录。';

  @override
  String errorRequestFailed(Object status) {
    return '请求失败（$status）。';
  }

  @override
  String get errorServerUnavailable => '服务器出现问题。请稍后重试。';

  @override
  String get filesAccountNotInitialized => '账户尚未完全初始化';

  @override
  String filesAvailableOffline(String name) {
    return '$name 已可离线使用';
  }

  @override
  String filesAvailableOfflineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个文件可离线使用',
    );
    return '$_temp0';
  }

  @override
  String filesAvailableOfflinePartial(int ok, int total) {
    return '$total 个文件中有 $ok 个可离线使用';
  }

  @override
  String filesCacheFailed(String error) {
    return '缓存失败：$error';
  }

  @override
  String get filesCancelled => '已取消';

  @override
  String get filesCannotBeUndone => '此操作无法撤销。';

  @override
  String get filesCannotDecryptKey => '无法解密文件密钥';

  @override
  String get filesCannotDecryptSharedKey => '无法解密共享文件密钥';

  @override
  String get filesCannotReadPath => '无法读取文件路径';

  @override
  String get filesChooseFolder => '选择文件夹';

  @override
  String get filesChunksLabel => '分块';

  @override
  String get filesCipherLabel => '加密算法';

  @override
  String get filesClear => '清除';

  @override
  String filesConvertFailed(String error) {
    return '转换失败：$error';
  }

  @override
  String get filesConvertToNote => '转换为笔记';

  @override
  String get filesConvertedToNote => '已转换为笔记';

  @override
  String filesCopiedToClipboard(String label) {
    return '$label已复制到剪贴板';
  }

  @override
  String get filesCopyLink => '复制链接';

  @override
  String get filesCreateFolder => '新建文件夹';

  @override
  String filesCreateFolderFailed(String error) {
    return '创建文件夹失败：$error';
  }

  @override
  String get filesCreateLink => '创建链接';

  @override
  String filesCreateLinkFailed(String error) {
    return '创建链接失败：$error';
  }

  @override
  String get filesCreatedLabel => '创建时间';

  @override
  String get filesDateLabel => '日期';

  @override
  String filesDeleteConfirmMessage(String name) {
    return '删除“$name”？此操作无法撤销。';
  }

  @override
  String filesDeleteCountTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 个项目？',
    );
    return '$_temp0';
  }

  @override
  String filesDeleteFailed(String error) {
    return '删除失败：$error';
  }

  @override
  String get filesDeleteFileTitle => '删除文件？';

  @override
  String get filesDeleteFolderTitle => '删除文件夹？';

  @override
  String get filesDeleted => '已删除';

  @override
  String filesDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已删除 $count 个项目',
    );
    return '$_temp0';
  }

  @override
  String get filesDetails => '详情';

  @override
  String get filesDiscard => '放弃';

  @override
  String get filesDownloadingForOffline => '正在下载以供离线使用……';

  @override
  String get filesDropToUpload => '拖放文件以上传';

  @override
  String get filesEmptyFolder => '空文件夹';

  @override
  String get filesEmptyAction => '添加您的第一个文件';

  @override
  String get filesEmptyTitle => '还没有文件';

  @override
  String get filesEncryptedFallback => '（已加密）';

  @override
  String filesEncryptedPlaceholder(String id) {
    return '[已加密] $id...';
  }

  @override
  String get filesExport => '导出';

  @override
  String get filesExportBulkBody =>
      '每个文件都会先下载并解密。这可能需要一些时间，所有文件准备好后，您可以选择发送到哪里。';

  @override
  String filesExportBulkTitle(int count) {
    return '导出 $count 个文件？';
  }

  @override
  String get filesExportedNone => '无法导出任何文件';

  @override
  String filesExportedPartial(int success, int total) {
    return '已导出 $total 个文件中的 $success 个';
  }

  @override
  String filesBulkFoldersSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '将跳过 $count 个文件夹。',
    );
    return '$_temp0';
  }

  @override
  String get filesBulkLargeExport => '此次导出内容较多，可能需要几分钟。';

  @override
  String get filesBulkLargeDownload => '此次下载内容较多，可能需要几分钟。';

  @override
  String filesExportFailed(String error) {
    return '导出失败：$error';
  }

  @override
  String get filesExportStarted => '导出已开始——完成后会打开分享面板';

  @override
  String filesExportingTo(String path) {
    return '正在导出到 $path';
  }

  @override
  String filesFailedUploadsHeader(int count) {
    return '上传失败（$count）';
  }

  @override
  String filesFailedUploadsTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个上传失败',
    );
    return '$_temp0';
  }

  @override
  String get filesFolderCreated => '文件夹已创建';

  @override
  String get filesFolderLabel => '文件夹';

  @override
  String get filesFolderNameHint => '文件夹名称';

  @override
  String filesForkFailed(String error) {
    return '保存到您的网盘失败：$error';
  }

  @override
  String get filesForkFolderUnsupported => '文件夹无法保存到您的网盘';

  @override
  String get filesForkQuotaExceeded => '空间不足，无法将此文件保存到您的网盘';

  @override
  String filesForkSaved(String name) {
    return '已将“$name”保存到您的网盘';
  }

  @override
  String filesForkSaving(String name) {
    return '正在将“$name”保存到您的网盘……';
  }

  @override
  String get filesIdLabel => 'ID';

  @override
  String get filesLeave => '退出';

  @override
  String filesLeaveShareBody(String name) {
    return '您之后将无法再访问“$name”。您已经下载的内容仍会保留——端到端加密无法收回已在您设备上解密的内容，所有者也无法取消这部分共享。';
  }

  @override
  String get filesLeaveShareTitle => '退出此共享？';

  @override
  String get filesLinkCopied => '链接已复制到剪贴板';

  @override
  String get filesLinkCreatedTitle => '链接已创建';

  @override
  String filesLoadFailed(String error) {
    return '加载文件失败：$error';
  }

  @override
  String filesLoadSharedFailed(String error) {
    return '加载共享项目失败：$error';
  }

  @override
  String get filesMakeAvailableOffline => '设为可离线使用';

  @override
  String get filesOfflineBulkBody => '加密副本将下载到此设备。这可能需要一些时间。已经离线的文件保持不变。';

  @override
  String filesOfflineBulkTitle(int count) {
    return '将 $count 个文件设为可离线使用？';
  }

  @override
  String get filesOfflineNone => '没有可设为离线的内容';

  @override
  String get filesMembers => '成员';

  @override
  String get filesMoreActions => '更多操作';

  @override
  String filesMoveFailed(String error) {
    return '移动失败：$error';
  }

  @override
  String get filesMoveHere => '移动到这里';

  @override
  String filesMoveItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '移动 $count 个项目',
    );
    return '$_temp0';
  }

  @override
  String get filesMoveToTitle => '移动到……';

  @override
  String get filesMyFiles => '我的文件';

  @override
  String get filesNameInvalid => '名称无效';

  @override
  String get filesNameInvalidChars => '名称不能包含 / 或 \\';

  @override
  String get filesNameLabel => '名称';

  @override
  String get filesNewNameHint => '新名称';

  @override
  String get filesNoAccessToLeave => '您没有权限退出';

  @override
  String get filesNoSubfolders => '没有子文件夹';

  @override
  String get filesNotAuthenticated => '未通过身份验证';

  @override
  String get filesOfflineChip => '离线';

  @override
  String get filesOfflineCopyRemoved => '离线副本已移除';

  @override
  String get filesOpsUnavailable => '文件操作不可用';

  @override
  String get filesOpsUnavailableNoKey => '文件操作不可用（没有私钥）';

  @override
  String filesOwnedBy(String name) {
    return '所有者：$name';
  }

  @override
  String filesPinnedForOffline(String name) {
    return '$name 已固定为可离线使用';
  }

  @override
  String get filesPreparing => '正在准备……';

  @override
  String get filesPreview => '预览';

  @override
  String get filesPublicKeyUnavailable => '公钥不可用';

  @override
  String get filesQueued => '排队中';

  @override
  String get filesRefresh => '刷新';

  @override
  String get filesRemoveOfflineCopy => '移除离线副本';

  @override
  String filesRenameFailed(String error) {
    return '重命名失败：$error';
  }

  @override
  String get filesRenamed => '已重命名';

  @override
  String filesRevokeFailed(String error) {
    return '撤销失败：$error';
  }

  @override
  String get filesRootFolder => '根目录';

  @override
  String get filesSaveFileDialogTitle => '保存文件';

  @override
  String get filesSaveToMyDrive => '保存到我的网盘';

  @override
  String get filesSelect => '选择';

  @override
  String get filesSelectAll => '全选';

  @override
  String get filesSelectFilesTooltip => '选择文件';

  @override
  String filesSelectedCount(int count) {
    return '已选择 $count 项';
  }

  @override
  String filesShareFailed(String error) {
    return '共享失败：$error';
  }

  @override
  String get filesSharedItemsNeedConnection => '共享项目需要网络连接。';

  @override
  String filesSharedWith(int count) {
    return '已与 $count 人共享';
  }

  @override
  String get filesSizeLabel => '大小';

  @override
  String get filesSortTooltip => '排序';

  @override
  String get filesStillUploading => '此文件仍在上传——请稍等片刻。';

  @override
  String get filesTakePhoto => '拍照';

  @override
  String get filesTheseFolders => '这些文件夹';

  @override
  String get filesTitle => '文件';

  @override
  String filesTransferActive(String verb, String fileName) {
    return '$verb $fileName';
  }

  @override
  String filesTransferActiveMore(String verb, String fileName, int count) {
    return '$verb $fileName（另有 $count 个）';
  }

  @override
  String filesTransferCancelled(String fileName) {
    return '$fileName — 已取消';
  }

  @override
  String filesTransferDone(String fileName) {
    return '$fileName — 已完成';
  }

  @override
  String filesTransferDoneSize(String size) {
    return '已完成  $size';
  }

  @override
  String filesTransferFailed(String fileName) {
    return '$fileName — 失败';
  }

  @override
  String filesTransferQueued(String fileName) {
    return '$fileName — 排队中';
  }

  @override
  String filesTransfersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个传输',
    );
    return '$_temp0';
  }

  @override
  String get filesTransfersDismissTooltip => '关闭——传输会在后台继续';

  @override
  String get filesTransfersMinimizeTooltip => '最小化';

  @override
  String get filesTransfersTitle => '传输';

  @override
  String get filesTypeLabel => '类型';

  @override
  String get filesUnknownError => '未知错误';

  @override
  String filesUploadFailed(String error) {
    return '上传失败：$error';
  }

  @override
  String get filesUploadFile => '上传文件';

  @override
  String get filesUploadHere => '上传到这里';

  @override
  String get filesUploadMedia => '上传媒体';

  @override
  String get filesUploadTo => '上传到……';

  @override
  String filesUploadingChunks(int stored, int total) {
    return '正在上传…… $stored/$total 个分块';
  }

  @override
  String filesViewAsTooltip(String mode) {
    return '查看方式：$mode';
  }

  @override
  String get filesViewIcons => '图标';

  @override
  String get filesViewList => '列表';

  @override
  String get filesViewTree => '树形';

  @override
  String get filesYourDrive => '您的网盘';

  @override
  String get languageSubtitle => '应用显示语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageTitle => '语言';

  @override
  String get linksCopiedToClipboard => '链接已复制到剪贴板';

  @override
  String get linksCopyTooltip => '复制链接';

  @override
  String get linksCouldNotDecrypt => '无法解密链接';

  @override
  String linksDeleteBody(String name) {
    return '这会移除“$name”的共享链接。文件本身不会被删除。';
  }

  @override
  String linksDeleteFailed(String error) {
    return '删除失败：$error';
  }

  @override
  String get linksDeleteLink => '删除链接';

  @override
  String get linksDeleteTitle => '删除链接？';

  @override
  String get linksDeleted => '链接已删除';

  @override
  String linksDownloadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '下载 $count 次',
    );
    return '$_temp0';
  }

  @override
  String get linksEmptySubtitle => '可从任意文件的上下文菜单中创建链接';

  @override
  String get linksEmptyTitle => '没有共享链接';

  @override
  String get linksExpired => '已过期';

  @override
  String linksExpiresInDays(int days) {
    return '$days 天后过期';
  }

  @override
  String linksExpiresInHours(int hours) {
    return '$hours 小时后过期';
  }

  @override
  String get linksExpiresSoon => '即将过期';

  @override
  String get linksExpiryRemoved => '已移除过期时间——链接永不过期';

  @override
  String get linksExpiryUpdated => '过期时间已更新';

  @override
  String get linksNotAuthenticated => '未通过身份验证';

  @override
  String get linksRemoveExpiry => '移除过期时间';

  @override
  String get linksSetExpiry => '设置过期时间';

  @override
  String get linksUnknownCipher => '加密链接（请更新应用后查看）';

  @override
  String linksUpdateFailed(String error) {
    return '更新失败：$error';
  }

  @override
  String get notesAuthorAnonymous => '匿名';

  @override
  String get notesAuthorYou => '您';

  @override
  String get notesBlockquote => '引用';

  @override
  String get notesBold => '加粗';

  @override
  String get notesBulletList => '无序列表';

  @override
  String get notesCannotDecrypt => '无法解密文件';

  @override
  String get notesCannotOpenNoKey => '无法打开——解密密钥不可用';

  @override
  String notesChunkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个分块',
    );
    return '$_temp0';
  }

  @override
  String get notesClearHistoryBody => '此笔记的所有历史版本都将被永久删除。当前笔记会保留。';

  @override
  String get notesClearHistoryTitle => '清除全部历史？';

  @override
  String get notesClearHistoryTooltip => '清除全部历史';

  @override
  String get notesCloseEditor => '关闭编辑器';

  @override
  String get notesCloseNote => '关闭笔记';

  @override
  String get notesCode => '代码块';

  @override
  String get notesConflictBody => '服务器上有另一个会话对此笔记尚未完成的保存。覆盖将会丢弃该会话即将提交的内容。';

  @override
  String get notesConflictDiscardMine => '放弃我的更改';

  @override
  String get notesConflictOverwrite => '丢弃远端版本，保存我的版本';

  @override
  String get notesConflictTitle => '另一个保存正在进行';

  @override
  String notesCreateFolderFailed(String error) {
    return '创建文件夹失败：$error';
  }

  @override
  String notesCreateFolderIn(String folder) {
    return '在“$folder”中新建文件夹';
  }

  @override
  String get notesCreateFolderInRoot => '在根目录中新建文件夹';

  @override
  String get notesCreateHere => '在这里创建';

  @override
  String notesCreateNoteFailed(String error) {
    return '创建笔记失败：$error';
  }

  @override
  String notesCreateNoteIn(String folder) {
    return '在“$folder”中新建笔记';
  }

  @override
  String get notesCreateNoteInRoot => '在根目录中新建笔记';

  @override
  String notesCreatedNote(String name) {
    return '已创建“$name”';
  }

  @override
  String get notesCreatedNoteMissingKey => '已创建的笔记缺少加密密钥';

  @override
  String get notesDeleteAll => '全部删除';

  @override
  String notesDeleteFolderBody(String name) {
    return '“$name”及其中的所有内容都将被永久删除。';
  }

  @override
  String notesDeleteFolderFailed(String error) {
    return '删除文件夹失败：$error';
  }

  @override
  String get notesDeleteFolderTitle => '删除文件夹？';

  @override
  String notesDeleteNoteBody(String name) {
    return '“$name”将被永久删除。';
  }

  @override
  String notesDeleteNoteFailed(String error) {
    return '删除失败：$error';
  }

  @override
  String get notesDeleteNoteTitle => '删除笔记？';

  @override
  String get notesDeleteThisVersion => '删除此版本';

  @override
  String notesDeleteVersionFailed(String error) {
    return '删除失败：$error';
  }

  @override
  String notesDeleteVersionMsg(int version, String date) {
    return '永久删除 $date 的 v$version。此操作无法撤销。';
  }

  @override
  String notesDeleteVersionTitle(int version) {
    return '删除 v$version？';
  }

  @override
  String get notesDetails => '详情';

  @override
  String get notesDiscard => '放弃';

  @override
  String get notesEmptyHint => '点击侧边栏的 + 按钮创建一篇。';

  @override
  String get notesEmptyTitle => '还没有笔记';

  @override
  String notesEncryptedFallback(String id) {
    return '[已加密] $id…';
  }

  @override
  String get notesEncryptedName => '（已加密）';

  @override
  String get notesExport => '导出';

  @override
  String notesExportFailed(String error) {
    return '导出失败：$error';
  }

  @override
  String get notesExportStarted => '导出已开始——准备好后会打开分享面板';

  @override
  String get notesExportToPdf => '导出为 PDF';

  @override
  String notesExportingTo(String path) {
    return '正在导出到 $path';
  }

  @override
  String get notesFileNotFound => '找不到文件';

  @override
  String get notesFind => '查找';

  @override
  String get notesFindClose => '关闭查找';

  @override
  String get notesFindCaseSensitive => '区分大小写';

  @override
  String notesFindMatches(int index, int count) {
    return '第 $index 个，共 $count 个';
  }

  @override
  String get notesFindNext => '下一个匹配项';

  @override
  String get notesFindPrev => '上一个匹配项';

  @override
  String get notesFolderName => '文件夹';

  @override
  String get notesFolderNameHint => '我的文件夹';

  @override
  String notesForkFailed(String error) {
    return '保存副本失败：$error';
  }

  @override
  String notesHeading(int level) {
    return '标题 $level';
  }

  @override
  String get notesHideSidebar => '隐藏侧边栏';

  @override
  String get notesHideKeyboard => '隐藏键盘';

  @override
  String get notesHistory => '版本历史';

  @override
  String notesHistoryNamed(String name) {
    return '历史 · $name';
  }

  @override
  String get notesItalic => '斜体';

  @override
  String get notesKeyUnavailable => '无法解密——文件密钥或客户端不可用';

  @override
  String get notesLoadFailed => '加载失败';

  @override
  String notesLoadNotesFailed(String error) {
    return '加载笔记失败：$error';
  }

  @override
  String get notesMetadataUnavailable => '文件元数据不可用';

  @override
  String notesModified(String when) {
    return '修改于 $when';
  }

  @override
  String get notesMore => '更多';

  @override
  String get notesMoreActions => '更多操作';

  @override
  String notesMoveFailed(String error) {
    return '移动失败：$error';
  }

  @override
  String get notesMoveHere => '移动到这里';

  @override
  String get notesMoveToTitle => '移动到';

  @override
  String get notesMoved => '已移动';

  @override
  String get notesNameRequired => '请填写名称';

  @override
  String get notesNewFolder => '新建文件夹';

  @override
  String notesNewIn(String name) {
    return '在 $name 中新建笔记或文件夹';
  }

  @override
  String get notesNewNote => '新建笔记';

  @override
  String get notesNoHistory => '还没有历史记录。编辑笔记即可开始记录。';

  @override
  String get notesNoServerId => '服务器未返回 ID';

  @override
  String get notesNotAuthenticated => '未通过身份验证';

  @override
  String get notesNotSignedIn => '未登录';

  @override
  String get notesNoteNameHint => '我的笔记';

  @override
  String get notesNumberedList => '有序列表';

  @override
  String notesPdfExportFailed(String error) {
    return 'PDF 导出失败：$error';
  }

  @override
  String get notesPreview => '预览';

  @override
  String notesPreviewFailed(String error) {
    return '预览失败：$error';
  }

  @override
  String notesPurgeFailed(String error) {
    return '清除失败：$error';
  }

  @override
  String get notesRecentHeader => '最近的笔记';

  @override
  String get notesRedo => '重做';

  @override
  String notesRenameFailed(String error) {
    return '重命名失败：$error';
  }

  @override
  String notesRenameFolderFailed(String error) {
    return '重命名文件夹失败：$error';
  }

  @override
  String get notesRenameNote => '重命名笔记';

  @override
  String get notesResetZoom => '重置缩放';

  @override
  String get notesRestore => '恢复';

  @override
  String get notesRestoreAsNew => '恢复为新笔记';

  @override
  String notesRestoreFailed(String error) {
    return '恢复失败：$error';
  }

  @override
  String get notesRestoreHere => '原地恢复';

  @override
  String get notesRestoreThisVersion => '恢复此版本';

  @override
  String notesRestoreVersionMsg(int version, String date) {
    return '这会用 $date 的 v$version 替换当前内容。您当前的版本会保留在历史记录中，之后可以撤销恢复。';
  }

  @override
  String notesRestoreVersionTitle(int version) {
    return '恢复 v$version？';
  }

  @override
  String notesRestoredVersion(int version) {
    return '已恢复 v$version';
  }

  @override
  String get notesRootName => '根目录';

  @override
  String get notesSaveAndClose => '保存并关闭';

  @override
  String notesSaveFailed(String error) {
    return '保存失败：$error';
  }

  @override
  String get notesSaveNoteDialogTitle => '保存笔记';

  @override
  String get notesShowSidebar => '显示侧边栏';

  @override
  String get notesSidebarEmpty => '没有笔记或文件夹';

  @override
  String get notesSidebarHeader => '笔记';

  @override
  String get notesStillUploading => '此笔记仍在上传。如果一直卡住，请在“文件”标签页中删除它并重新创建。';

  @override
  String get notesStrikethrough => '删除线';

  @override
  String get notesTable => '表格';

  @override
  String get notesTaskList => '清单';

  @override
  String get notesThisFolder => '此文件夹';

  @override
  String get notesThisNote => '此笔记';

  @override
  String get notesTitle => '笔记';

  @override
  String get notesUndo => '撤销';

  @override
  String get notesUnsavedChangesBody => '您有未保存的更改。您想怎么处理？';

  @override
  String notesUnsavedChangesTitle(String name) {
    return '未保存的更改 — $name';
  }

  @override
  String get notesUntitled => '无标题';

  @override
  String get notesZoomIn => '放大';

  @override
  String get notesZoomOut => '缩小';

  @override
  String get previewCannotDecrypt => '无法解密文件';

  @override
  String get previewDecryptAfterDownloadFailed => '下载后解密失败';

  @override
  String previewDeleteFailed(String error) {
    return '删除失败：$error';
  }

  @override
  String previewDeleteFileBody(String name) {
    return '删除“$name”？此操作无法撤销。';
  }

  @override
  String get previewDeleteFileTitle => '删除文件？';

  @override
  String get previewDownloadFailed => '下载失败';

  @override
  String get previewExport => '导出';

  @override
  String get previewFailedToLoadImage => '加载图片失败';

  @override
  String previewFailedToRenderPage(String error) {
    return '渲染页面失败：$error';
  }

  @override
  String get previewNoPreviewAvailable => '无法预览';

  @override
  String get previewNoPreviewableFiles => '没有可预览的文件';

  @override
  String previewPageCounter(int current, int total) {
    return '第 $current / $total 页';
  }

  @override
  String get previewSaveFileTitle => '保存文件';

  @override
  String previewShowingFirstMb(String size) {
    return '正在显示 $size 中的前 1 MB';
  }

  @override
  String relativeDaysAgo(int days) {
    return '$days 天前';
  }

  @override
  String relativeHoursAgo(int hours) {
    return '$hours 小时前';
  }

  @override
  String get relativeJustNow => '刚刚';

  @override
  String relativeMinutesAgo(int minutes) {
    return '$minutes 分钟前';
  }

  @override
  String get searchEmptyPrompt => '搜索您的文件';

  @override
  String searchEncryptedFileFallback(String id) {
    return '[已加密] $id...';
  }

  @override
  String searchFailed(String error) {
    return '搜索失败：$error';
  }

  @override
  String get searchHint => '搜索文件和笔记……';

  @override
  String get searchNoResults => '未找到结果';

  @override
  String serviceBugReportShareText(String email) {
    return '请描述问题发生时您正在进行的操作，包括重现步骤。\n\n发送至：$email';
  }

  @override
  String get serviceBugReportSubject => 'Hoodik 问题报告';

  @override
  String get serviceDownloadCancelled => '下载已取消';

  @override
  String get serviceDownloadFailed => '下载失败';

  @override
  String get serviceFileAlreadyExists => '文件已存在';

  @override
  String get serviceTransferSelectionName => '所选项目';

  @override
  String get serviceUploadPartialConflict => '一个同名的中断上传包含不同的内容。请删除它后再上传此文件。';

  @override
  String get serviceFileNoEncryptionKey => '文件没有加密密钥';

  @override
  String get serviceLandingBranchFiles => '文件';

  @override
  String get serviceLandingBranchNotes => '笔记';

  @override
  String get serviceNotificationDownloadComplete => '下载完成';

  @override
  String get serviceNotificationReady => '就绪';

  @override
  String get serviceNotificationUploadComplete => '上传完成';

  @override
  String get serviceOfflineManagerUnavailable => '离线管理器不可用';

  @override
  String get serviceThemeModeDark => '深色';

  @override
  String get serviceThemeModeLight => '浅色';

  @override
  String get serviceThemeModeSystem => '跟随系统';

  @override
  String get serviceTransferCancelled => '已取消';

  @override
  String get serviceTransferDecrypting => '正在解密';

  @override
  String get serviceTransferDownloading => '正在下载';

  @override
  String get serviceTransferEncrypting => '正在加密';

  @override
  String get serviceTransferUploading => '正在上传';

  @override
  String get serviceUploadCancelled => '上传已取消';

  @override
  String get serviceUploadFailed => '上传失败';

  @override
  String get serviceUploadWorkerUnavailable =>
      '上传需要处于活动状态的加密工作进程和 tar 传输。请重启应用后重试。';

  @override
  String get sharesAccessRevoked => '访问权限已撤销';

  @override
  String sharesAccessRevokedFor(String email) {
    return '已撤销 $email 的访问权限';
  }

  @override
  String get sharesAddFiles => '添加文件';

  @override
  String get sharesAddMember => '添加成员';

  @override
  String sharesAddMemberFailed(String error) {
    return '添加成员失败：$error';
  }

  @override
  String sharesAddMemberToGroup(String group) {
    return '向 $group 添加成员';
  }

  @override
  String get sharesAddedByCoOwner => '由共同所有者添加';

  @override
  String get sharesAddedByOwner => '由所有者添加';

  @override
  String get sharesAddedByUnknown => '添加者未知';

  @override
  String get sharesAllowAddFiles => '允许对方添加新文件';

  @override
  String get sharesAuditARecipient => '一位接收者';

  @override
  String get sharesAuditARecipientCapital => '一位接收者';

  @override
  String get sharesAuditAccessFallback => '访问权限';

  @override
  String get sharesAuditBadgeMismatch => '不匹配';

  @override
  String get sharesAuditBadgeSystem => '系统';

  @override
  String get sharesAuditBadgeVerified => '已验证';

  @override
  String sharesAuditCoOwnerRevoked(String recipient, String file) {
    return '$recipient 通过共同所有者获得的对 $file 的访问权限已被撤销';
  }

  @override
  String sharesAuditEdited(String sender, String file) {
    return '$sender 编辑了共享文件 $file';
  }

  @override
  String get sharesAuditEmpty => '还没有共享活动。当您共享文件、更改角色或撤销访问权限时，事件会显示在这里。';

  @override
  String sharesAuditEvicted(String recipient, String file) {
    return '$recipient 失去了对 $file 的访问权限（级联）';
  }

  @override
  String sharesAuditFileIdLabel(String head) {
    return '文件 $head…';
  }

  @override
  String sharesAuditForked(String sender, String file) {
    return '$sender 将 $file 的副本保存到了自己的网盘';
  }

  @override
  String sharesAuditGrant(String sender, String file, String recipient) {
    return '$sender 将 $file 共享给了 $recipient';
  }

  @override
  String sharesAuditGrantAsRole(
    String sender,
    String file,
    String recipient,
    String role,
  ) {
    return '$sender 将 $file 以$role身份共享给了 $recipient';
  }

  @override
  String sharesAuditKeyRotation(String sender) {
    return '$sender 轮换了其账户加密密钥';
  }

  @override
  String get sharesAuditLegendMismatch => '验证失败——请勿信任此行';

  @override
  String get sharesAuditLegendSystem => '由服务器记录的级联事件，无签名';

  @override
  String get sharesAuditLegendVerified => '签名和链校验均通过';

  @override
  String get sharesAuditLinkBroken => '与上一条可见事件的链连接已断开。';

  @override
  String get sharesAuditLoadFailed => '无法加载您的共享活动。';

  @override
  String get sharesAuditLoadFailedOffline =>
      '无法加载您的共享活动。查看活动需要连接服务器——请在恢复网络后重试。';

  @override
  String sharesAuditMovedOut(String sender, String file) {
    return '$sender 将 $file 移出了共享文件夹';
  }

  @override
  String get sharesAuditPageBoundaryNote => '此链中更早的事件位于另一页';

  @override
  String get sharesAuditRecipientFallback => '接收者';

  @override
  String sharesAuditReshared(String sender, String file, String recipient) {
    return '$sender 将 $file 再次共享给了 $recipient';
  }

  @override
  String sharesAuditResharedAsRole(
    String sender,
    String file,
    String recipient,
    String role,
  ) {
    return '$sender 将 $file 以$role身份再次共享给了 $recipient';
  }

  @override
  String sharesAuditRestored(String sender, String file) {
    return '$sender 恢复了共享文件 $file 的先前版本';
  }

  @override
  String sharesAuditRevoked(String sender, String recipient, String file) {
    return '$sender 撤销了 $recipient 对 $file 的访问权限';
  }

  @override
  String sharesAuditRoleChanged(String sender, String recipient, String file) {
    return '$sender 更改了 $recipient 在 $file 上的角色';
  }

  @override
  String sharesAuditRoleChangedFromTo(
    String sender,
    String recipient,
    String file,
    String before,
    String after,
  ) {
    return '$sender 将 $recipient 在 $file 上的角色从$before改为$after';
  }

  @override
  String get sharesAuditSelfHashMismatch => '行内容与其存储的哈希不匹配。';

  @override
  String sharesAuditShowingRecent(int shown, int total) {
    return '正在显示 $total 条事件中最近的 $shown 条。';
  }

  @override
  String get sharesAuditSignatureFailed => '此事件的签名验证失败。';

  @override
  String get sharesAuditSystemSender => '系统';

  @override
  String get sharesAuditTamperedBody => '此事件未通过验证。请对其内容保持怀疑，并向文件所有者报告。';

  @override
  String sharesAuditUploaded(String sender, String file) {
    return '$sender 上传了文件到共享文件夹 $file';
  }

  @override
  String get sharesCannotAddSelfToGroup => '您不能将自己添加到群组。';

  @override
  String get sharesCannotDecryptFileKey => '无法解密文件密钥';

  @override
  String get sharesCannotShareWithSelf => '您不能与自己共享。';

  @override
  String get sharesChangeRole => '更改角色';

  @override
  String get sharesDeleteGroup => '删除群组';

  @override
  String sharesDeleteGroupBody(String name) {
    return '删除“$name”？已经与这些人共享的文件仍保持共享；只是该群组会作为保存的选择被移除。';
  }

  @override
  String get sharesDeleteGroupTitle => '删除群组？';

  @override
  String get sharesDestinationIsShared => '目标位置本身是一个共享文件夹。请选择私人文件夹或您的网盘根目录。';

  @override
  String get sharesEmailPlaceholder => 'someone@example.com';

  @override
  String get sharesEmailUnknownCannotChangeRole => '电子邮箱未知——无法更改角色';

  @override
  String get sharesEnterMemberEmailFirst => '请先输入成员的电子邮箱。';

  @override
  String get sharesEnterRecipientEmailFirst => '请先输入接收者的电子邮箱。';

  @override
  String get sharesEveryoneCanRead => '列出的所有人都能读取此文件夹中的每个文件。';

  @override
  String sharesEvictFailed(String error) {
    return '移除失败：$error';
  }

  @override
  String get sharesFindUser => '查找用户';

  @override
  String get sharesGiveGroupName => '请为群组命名。';

  @override
  String sharesGroupCreateFailed(String error) {
    return '无法创建群组：$error';
  }

  @override
  String get sharesGroupDeleteFailed => '无法删除群组。';

  @override
  String sharesGroupDeleted(String name) {
    return '“$name”已删除。';
  }

  @override
  String get sharesGroupLabel => '群组';

  @override
  String sharesGroupMemberKeyUnverified(String email) {
    return '无法验证某位群组成员的密钥——已拒绝共享。（$email）';
  }

  @override
  String get sharesGroupNameLabel => '群组名称';

  @override
  String get sharesGroupNamePlaceholder => '例如：市场团队';

  @override
  String get sharesGroupNameTaken => '已存在同名群组。';

  @override
  String get sharesGroupNoOneElse => '此群组还没有其他可共享的成员。';

  @override
  String sharesGroupReady(String name) {
    return '“$name”已准备好添加成员。';
  }

  @override
  String sharesGroupRenameFailed(String error) {
    return '无法重命名群组：$error';
  }

  @override
  String get sharesGroupRoleCoOwnerDescription => '共同所有者——还可以管理成员和重命名。';

  @override
  String get sharesGroupRoleEditorDescription => '编辑者——可以将文件共享到群组。';

  @override
  String get sharesGroupRoleLabel => '群组角色';

  @override
  String get sharesGroupRoleOwnerDescription => '所有者——完全控制群组。';

  @override
  String get sharesGroupRoleReaderDescription => '阅读者——只能查看群组。';

  @override
  String get sharesGroupsExplainer => '群组可以让您一次与群组中的所有人共享。';

  @override
  String get sharesGroupsLoadFailed => '无法加载您的群组。';

  @override
  String get sharesInvalidEmail => '这看起来不是一个电子邮箱地址。';

  @override
  String sharesItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个项目',
    );
    return '$_temp0';
  }

  @override
  String get sharesKeyFingerprintMismatch => '此账户的密钥与指纹不匹配。共享已被阻止——请勿继续。';

  @override
  String get sharesLookupFailed => '无法查找该用户。';

  @override
  String sharesMemberAddedToGroup(String email, String group) {
    return '$email 已加入“$group”。';
  }

  @override
  String sharesMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 位成员',
    );
    return '$_temp0';
  }

  @override
  String get sharesMemberEmailLabel => '成员电子邮箱';

  @override
  String sharesMemberNowRole(String email, String role) {
    return '$email 现在是$role。';
  }

  @override
  String get sharesMemberOfHeader => '已加入的群组';

  @override
  String get sharesMemberRemoveFailed => '无法移除该成员。';

  @override
  String get sharesMemberRemoved => '成员已移除。';

  @override
  String get sharesMemberRoleChangeFailed => '无法更改该成员的角色。';

  @override
  String sharesMembersCount(int count) {
    return '成员（$count）';
  }

  @override
  String get sharesMembersLoadFailed => '无法加载成员列表。';

  @override
  String get sharesMembersLoadFailedOffline =>
      '无法加载成员列表。查看成员名单需要连接服务器——请在恢复网络后重试。';

  @override
  String get sharesMembersTitle => '成员';

  @override
  String get sharesMismatchAcknowledge => '我已通过其他渠道与接收者核实了这个新指纹。';

  @override
  String get sharesMoveAndShare => '移动并共享';

  @override
  String get sharesMoveAndShareTitle => '移动并共享文件夹？';

  @override
  String get sharesMoveCheckFailed => '无法确认这些项目所在的位置。请检查网络连接后重试。';

  @override
  String sharesMoveFailed(String error) {
    return '移动失败：$error';
  }

  @override
  String sharesMoveWillMove(String folder, String destination, String items) {
    return '将“$folder”移动到“$destination”后，它及其$items都会被移动。';
  }

  @override
  String sharesMoveWillShare(
    String folder,
    String destination,
    String items,
    String members,
  ) {
    return '将“$folder”移动到“$destination”后，它及其$items将与$members共享。';
  }

  @override
  String sharesMovedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已移动 $count 个项目',
    );
    return '$_temp0';
  }

  @override
  String sharesNamesAndOthers(String first, String second, int count) {
    return '$first、$second 等另外 $count 人';
  }

  @override
  String get sharesNewGroup => '新建群组';

  @override
  String get sharesNewShareGroup => '新建共享群组';

  @override
  String get sharesNoAccessYet => '还没有人拥有访问权限。';

  @override
  String get sharesNoLongerHaveAccess => '您已无法访问此文件夹。';

  @override
  String get sharesNoMemberOfGroups => '还没有人把您加入群组。';

  @override
  String get sharesNoMembersYet => '还没有成员——添加成员后即可与此群组共享。';

  @override
  String get sharesNoOwnedGroups => '您还没有创建任何群组。群组可以让您一次与多人共享。';

  @override
  String get sharesNoUserWithEmail => '没有使用该电子邮箱的 Hoodik 用户。';

  @override
  String get sharesNotAuthenticated => '未通过身份验证。';

  @override
  String get sharesNotGroupEditor => '您还不是任何群组的编辑者。请创建一个群组，或请群组所有者将您设为编辑者。';

  @override
  String get sharesOnlyOwnedIntoShared => '您只能将自己拥有的文件移动到共享文件夹中。';

  @override
  String get sharesOnlyOwnerCanMoveOut => '只有所有者才能将文件移出共享文件夹。';

  @override
  String get sharesOnlyOwnerCanMoveThisOut => '只有所有者才能将此文件移出共享文件夹。';

  @override
  String sharesOwnedBy(String email) {
    return '所有者：$email';
  }

  @override
  String get sharesOwnedGroupsHeader => '我拥有的群组';

  @override
  String get sharesOwnerCannotBeRemoved => '不能移除所有者。';

  @override
  String get sharesPeopleWithAccess => '有访问权限的人';

  @override
  String get sharesPickEditorToEnable => '选择“编辑者”或“共同所有者”后可启用';

  @override
  String sharesPreparingAccess(int done, int total) {
    return '正在准备访问权限（$done / $total）';
  }

  @override
  String get sharesPreviouslyTrusted => '之前信任的';

  @override
  String get sharesRecipientEmailLabel => '接收者电子邮箱';

  @override
  String get sharesRecipientsLoadFailed => '无法加载现有接收者。';

  @override
  String get sharesRefresh => '刷新';

  @override
  String get sharesRemoveMember => '移除成员';

  @override
  String sharesRemoveMemberBody(String email, String name) {
    return '将 $email 从“$name”中移除？已经与此人共享的文件仍保持共享；下次您与此群组共享时，将不再包含此人。';
  }

  @override
  String get sharesRemoveMemberTitle => '移除成员？';

  @override
  String get sharesRenameGroup => '重命名群组';

  @override
  String sharesRenamedTo(String name) {
    return '已重命名为“$name”。';
  }

  @override
  String get sharesRevoke => '撤销';

  @override
  String get sharesRevokeAccessTitle => '撤销访问权限？';

  @override
  String sharesRevokeCascadeExtra(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项共享',
    );
    return '这还会移除其在此文件夹下授予的 $_temp0。';
  }

  @override
  String sharesRevokeFailed(String error) {
    return '撤销失败：$error';
  }

  @override
  String sharesRevokeFileBody(String email) {
    return '$email 将无法再打开此文件。';
  }

  @override
  String sharesRevokeFolderBody(String name, String folder) {
    return '$name 将无法再访问 $folder。';
  }

  @override
  String get sharesRoleCoOwner => '共同所有者';

  @override
  String get sharesRoleCoOwnerDescription => '共同所有者——可以查看、编辑、再次共享和保存副本。';

  @override
  String get sharesRoleEditor => '编辑者';

  @override
  String get sharesRoleEditorDescription => '编辑者——可以查看和编辑，不能再次共享。';

  @override
  String get sharesRoleLabel => '角色';

  @override
  String get sharesRoleOwner => '所有者';

  @override
  String get sharesRoleReader => '阅读者';

  @override
  String get sharesRoleReaderDescription => '阅读者——只能查看。';

  @override
  String get sharesServerReturnedNow => '服务器返回的当前指纹';

  @override
  String get sharesSetGroupRole => '设置群组角色';

  @override
  String sharesShareFailed(String error) {
    return '共享失败：$error';
  }

  @override
  String get sharesShareFileTitle => '共享文件';

  @override
  String get sharesShareFromShareMenu => '可从文件的共享菜单中将文件共享到此群组。';

  @override
  String get sharesShareToGroup => '共享到群组';

  @override
  String sharesShareToGroupFailed(String error) {
    return '共享到群组失败：$error';
  }

  @override
  String get sharesShareWithGroup => '与群组共享';

  @override
  String sharesSharedWith(String email) {
    return '已共享给 $email';
  }

  @override
  String get sharesSharedWithGroup => '已共享给群组。';

  @override
  String get sharesSharedWithMe => '与我共享';

  @override
  String get sharesSharingDisabled => '此服务器已禁用共享。';

  @override
  String sharesSubtreeTooLargeMove(int cap) {
    return '此文件夹包含超过 $cap 个文件。请改为移动其中的子文件夹。';
  }

  @override
  String sharesSubtreeTooLargeShare(int cap) {
    return '此文件夹包含超过 $cap 个文件。请改为共享其中的子文件夹。';
  }

  @override
  String get sharesTabActivity => '活动';

  @override
  String get sharesTabGroups => '群组';

  @override
  String get sharesTabPublicLinks => '公开链接';

  @override
  String get sharesTooManyLookups => '查找次数过多，请稍后重试。';

  @override
  String get sharesTrustFirstSight =>
      '首次与此账户共享。如果想确认无误，请通过其他渠道核对指纹——如果指纹日后发生变化，我们会醒目地提醒您。';

  @override
  String get sharesTrustMismatchBody =>
      '自您上次信任以来，此接收者的密钥指纹已更改。这可能是正常的密钥轮换——但也正是密钥替换攻击的表现。服务器无法区分两者；只有您能通过其他渠道核实。';

  @override
  String get sharesTrustVerified => '已验证——此指纹与您之前信任的指纹一致。';

  @override
  String sharesTwoNames(String first, String second) {
    return '$first 和 $second';
  }

  @override
  String get tabAccount => '账户';

  @override
  String get tabFiles => '文件';

  @override
  String get tabNotes => '笔记';

  @override
  String get tabSearch => '搜索';

  @override
  String get tabShare => '共享';

  @override
  String get widgetDismiss => '关闭';

  @override
  String widgetOutdatedServer(String version, String latest) {
    return '您的 Hoodik 服务器版本为 $version。请升级到 v$latest，以获得最新功能和问题修复。';
  }

  @override
  String widgetOutdatedServerNoLatest(String version) {
    return '您的 Hoodik 服务器版本为 $version。请升级到最新版本，以获得新功能和问题修复。';
  }

  @override
  String get widgetServerVersionUnknown => '早于 v1.16.0';

  @override
  String get widgetUpdate => '更新';

  @override
  String widgetUpdateAvailable(String version) {
    return 'Hoodik 有新版本（v$version）可用。';
  }

  @override
  String get widgetUpdateDownloaded => 'Hoodik 新版本已下载完成。';

  @override
  String get widgetUpdateRestart => '重启';

  @override
  String get searchRequiresUpdate => '搜索功能需要更新应用。您的文件是安全的——请更新 Hoodik 以重新搜索它们。';

  @override
  String get searchViewFolder => '查看文件夹';

  @override
  String get reindexTitle => '搜索索引升级';

  @override
  String get reindexExplanation =>
      '我们加强了文件名和笔记用于搜索的哈希方式，使其更难被破解。您的文件需要在此设备上重新建立索引才能使用新格式。笔记会在这里下载并解密，因此可能需要一些时间。尚未处理的文件不会出现在搜索结果中。';

  @override
  String reindexProgress(int done, int total) {
    return '已处理 $done 个，共 $total 个文件';
  }

  @override
  String reindexFailed(int count) {
    return '有 $count 个文件无法重新建立索引，下次会重试。';
  }

  @override
  String get reindexBackground => '在后台继续';

  @override
  String get reindexCancel => '取消';

  @override
  String get reindexDone => '完成';

  @override
  String get serverTooOldForSearch =>
      '此服务器版本过旧，不支持搜索。请联系服务器管理员将 Hoodik 更新到 2.5.0 或更高版本。';

  @override
  String get appBelowMinimumVersion => '此服务器需要更新版本的应用。请更新 Hoodik 以继续使用。';

  @override
  String get appBelowRecommendedVersion => '此服务器有更新版本的应用可用。';

  @override
  String get serverBelowMinimumTitle => '此服务器版本过旧';

  @override
  String serverBelowMinimumBody(String required, String reported) {
    return '安全使用此应用需要 Hoodik $required 或更高版本。此服务器报告的版本为 $reported。请更新服务器后重试。';
  }

  @override
  String get serverVersionUnknown => '一个无法确定的过旧版本';

  @override
  String get serverBelowRecommendedVersion =>
      '此服务器版本低于此应用所针对的版本。在服务器更新之前，部分功能可能缺失。';

  @override
  String get ownKeyMismatchSignInAgain => '此设备上的密钥与此账户不匹配。请重新登录后继续。';
}
