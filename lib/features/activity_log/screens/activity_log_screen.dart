import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/models/activity_log_model.dart';
import '../../../core/services/activity_log_service.dart';
import 'package:ftp_09_14_20225/generated/l10n/app_localizations.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';

class ActivityLogScreen extends StatefulWidget {
  final bool isEmbedded;
  const ActivityLogScreen({super.key, this.isEmbedded = false});

  @override
  State<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends State<ActivityLogScreen> {
  final ActivityLogService _logService = ActivityLogService();
  final TextEditingController _searchController = TextEditingController();

  List<ActivityLogModel> _logs = [];
  bool _isLoading = true;

  String _selectedProtocol = 'ALL';
  String _selectedResult = 'ALL';
  String _selectedAction = 'ALL';
  DateTime? _startDate;
  DateTime? _endDate;

  final List<String> _protocols = ['ALL', 'FTP', 'FTPS', 'HTTP', 'HTTPS'];
  final List<String> _results = ['ALL', 'success', 'failed', 'denied'];
  final List<String> _actions = [
    'ALL',
    'login',
    'upload',
    'download',
    'delete',
    'mkdir',
    'rename',
    'failed_login',
  ];

  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);
    final logs = await _logService.getLogs(
      protocol: _selectedProtocol == 'ALL' ? null : _selectedProtocol,
      result: _selectedResult == 'ALL' ? null : _selectedResult,
      action: _selectedAction == 'ALL' ? null : _selectedAction,
      username: _searchController.text.trim().isNotEmpty
          ? _searchController.text.trim()
          : null,
      startDate: _startDate,
      endDate: _endDate,
      limit: 300,
    );
    if (mounted) {
      setState(() {
        _logs = logs;
        _isLoading = false;
      });
    }
  }

  bool get _hasActiveFilters =>
      _selectedProtocol != 'ALL' ||
      _selectedResult != 'ALL' ||
      _selectedAction != 'ALL' ||
      _startDate != null ||
      _searchController.text.isNotEmpty;

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: (_startDate != null && _endDate != null)
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end.add(
          const Duration(hours: 23, minutes: 59, seconds: 59),
        );
      });
      _loadLogs();
    }
  }

  void _clearAllFilters() {
    setState(() {
      _selectedProtocol = 'ALL';
      _selectedResult = 'ALL';
      _selectedAction = 'ALL';
      _startDate = null;
      _endDate = null;
      _searchController.clear();
    });
    _loadLogs();
  }

  Future<void> _clearLogs() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Colors.orange,
              size: 24,
            ),
            const SizedBox(width: 10),
            Text(AppLocalizations.of(context)!.clearAllLogs),
          ],
        ),
        content: const Text(
          'Are you sure you want to permanently delete all server activity audit logs? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppLocalizations.of(context)!.clearAll),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _logService.clearLogs();
      _loadLogs();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.activityLogsCleared),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _pruneOldLogs() async {
    final pruned = await _logService.pruneOldLogs(days: 30);
    _loadLogs();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.prunedLogs(pruned)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _exportLogs(String format) async {
    String content;
    if (format == 'JSON') {
      content = await _logService.exportToJson(
        protocol: _selectedProtocol == 'ALL' ? null : _selectedProtocol,
        result: _selectedResult == 'ALL' ? null : _selectedResult,
        action: _selectedAction == 'ALL' ? null : _selectedAction,
        username: _searchController.text.trim().isNotEmpty
            ? _searchController.text.trim()
            : null,
        startDate: _startDate,
        endDate: _endDate,
      );
    } else {
      content = await _logService.exportToCsv(
        protocol: _selectedProtocol == 'ALL' ? null : _selectedProtocol,
        result: _selectedResult == 'ALL' ? null : _selectedResult,
        action: _selectedAction == 'ALL' ? null : _selectedAction,
        username: _searchController.text.trim().isNotEmpty
            ? _searchController.text.trim()
            : null,
        startDate: _startDate,
        endDate: _endDate,
      );
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        height: MediaQuery.of(context).size.height * 0.65,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$format Export',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: Text(AppLocalizations.of(context)!.copyAll),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: content));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppLocalizations.of(
                            context,
                          )!.copiedToClipboard(format),
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.surfaceVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    content,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final int successCount = _logs.where((l) => l.result == 'success').length;
    final int failedCount = _logs.where((l) => l.result != 'success').length;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.activityLogs),
        automaticallyImplyLeading: !widget.isEmbedded,
        actions: [
          // Filter toggle button with indicator
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: Icon(
                  _showFilters
                      ? Icons.filter_list_off_rounded
                      : Icons.filter_list_rounded,
                  color: _hasActiveFilters ? colorScheme.primary : null,
                ),
                tooltip: 'Filters',
                onPressed: () => setState(() => _showFilters = !_showFilters),
              ),
              if (_hasActiveFilters)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (val) {
              if (val == 'export_csv') {
                _exportLogs('CSV');
              } else if (val == 'export_json') {
                _exportLogs('JSON');
              } else if (val == 'prune') {
                _pruneOldLogs();
              } else if (val == 'clear') {
                _clearLogs();
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'export_csv',
                child: Row(
                  children: [
                    Icon(
                      Icons.table_chart_outlined,
                      size: 18,
                      color: Colors.blue.shade600,
                    ),
                    const SizedBox(width: 10),
                    Text(AppLocalizations.of(context)!.exportAsCSV),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'export_json',
                child: Row(
                  children: [
                    Icon(
                      Icons.data_object_outlined,
                      size: 18,
                      color: Colors.green.shade600,
                    ),
                    const SizedBox(width: 10),
                    Text(AppLocalizations.of(context)!.exportAsJSON),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'prune',
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_delete_outlined,
                      size: 18,
                      color: Colors.orange.shade600,
                    ),
                    const SizedBox(width: 10),
                    Text(AppLocalizations.of(context)!.autoPrune),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'clear',
                child: Row(
                  children: [
                    const Icon(
                      Icons.delete_sweep_outlined,
                      color: Colors.red,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      AppLocalizations.of(context)!.clearAllLogs,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search Bar ─────────────────────────────────────
          Container(
            color: colorScheme.surface,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: AppLocalizations.of(context)!.searchUsers,
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _loadLogs();
                        },
                      )
                    : null,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
              onSubmitted: (_) => _loadLogs(),
              onChanged: (v) {
                if (v.isEmpty) _loadLogs();
              },
            ),
          ),

          // ── Filter Panel (collapsible) ──────────────────────
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: _showFilters
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Container(
              color: colorScheme.surface,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  // Date picker row
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: Icon(
                            Icons.date_range_rounded,
                            size: 16,
                            color: _startDate != null
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
                          label: Text(
                            _startDate == null
                                ? 'Filter by date range'
                                : '${DateFormat('MMM d').format(_startDate!)} – ${DateFormat('MMM d').format(_endDate!)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: _startDate != null
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            foregroundColor: _startDate != null
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                            side: BorderSide(
                              color: _startDate != null
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: _pickDateRange,
                        ),
                      ),
                      if (_startDate != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          tooltip: AppLocalizations.of(
                            context,
                          )!.clearDateFilter,
                          style: IconButton.styleFrom(
                            padding: const EdgeInsets.all(8),
                          ),
                          onPressed: () {
                            setState(() {
                              _startDate = null;
                              _endDate = null;
                            });
                            _loadLogs();
                          },
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildFilterChipsRow(
                    'Protocol',
                    _protocols,
                    _selectedProtocol,
                    (val) {
                      setState(() => _selectedProtocol = val);
                      _loadLogs();
                    },
                  ),
                  const SizedBox(height: 8),
                  _buildFilterChipsRow('Result', _results, _selectedResult, (
                    val,
                  ) {
                    setState(() => _selectedResult = val);
                    _loadLogs();
                  }),
                  const SizedBox(height: 8),
                  _buildFilterChipsRow('Action', _actions, _selectedAction, (
                    val,
                  ) {
                    setState(() => _selectedAction = val);
                    _loadLogs();
                  }),
                  if (_hasActiveFilters) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        icon: const Icon(Icons.clear_all_rounded, size: 16),
                        label: Text(
                          AppLocalizations.of(context)!.clearAllFilters,
                          style: TextStyle(fontSize: 12),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          foregroundColor: colorScheme.error,
                        ),
                        onPressed: _clearAllFilters,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            secondChild: const SizedBox.shrink(),
          ),

          // ── Stats Banner ───────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: colorScheme.surfaceVariant.withValues(alpha: 0.4),
              border: Border(
                top: BorderSide(color: colorScheme.outlineVariant, width: 1),
                bottom: BorderSide(color: colorScheme.outlineVariant, width: 1),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_logs.length} log${_logs.length != 1 ? 's' : ''}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                Row(
                  children: [
                    _buildStatBadge(
                      '✓ $successCount',
                      Colors.green.shade700,
                      Colors.green.shade50,
                    ),
                    const SizedBox(width: 6),
                    _buildStatBadge(
                      '✕ $failedCount',
                      Colors.red.shade700,
                      Colors.red.shade50,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Log List ─────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _logs.isEmpty
                ? _buildEmptyState(context, colorScheme)
                : RefreshIndicator(
                    onRefresh: _loadLogs,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: _logs.length,
                      separatorBuilder: (ctx, i) => const SizedBox(height: 6),
                      itemBuilder: (ctx, i) => _buildLogCard(context, _logs[i]),
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: widget.isEmbedded
          ? null
          : const AppBottomNavBar(
              currentIndex: 2,
              enableDefaultNavigation: true,
            ),
    );
  }

  Widget _buildFilterChipsRow(
    String label,
    List<String> options,
    String selected,
    ValueChanged<String> onSelected,
  ) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: options.map((option) {
                final isSelected = selected == option;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(option),
                    selected: isSelected,
                    showCheckmark: false,
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    backgroundColor: theme.colorScheme.surfaceVariant,
                    selectedColor: theme.colorScheme.primary.withValues(
                      alpha: 0.12,
                    ),
                    side: BorderSide(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outlineVariant,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onSelected: (_) => onSelected(option),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatBadge(String text, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colorScheme.surfaceVariant.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 48,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No activity logs',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _hasActiveFilters
                  ? 'No logs match your current filters'
                  : 'Server events and file transfers will appear here',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            if (_hasActiveFilters) ...[
              const SizedBox(height: 16),
              TextButton.icon(
                icon: const Icon(Icons.clear_all_rounded),
                label: Text(AppLocalizations.of(context)!.clearFilters),
                onPressed: _clearAllFilters,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLogCard(BuildContext context, ActivityLogModel log) {
    final theme = Theme.of(context);
    final isSuccess = log.result == 'success';
    final isDenied = log.result == 'denied';

    final Color resultColor = isSuccess
        ? Colors.green.shade700
        : isDenied
        ? Colors.orange.shade700
        : Colors.red.shade700;

    final Color protocolColor = switch (log.protocol.toUpperCase()) {
      'FTPS' => Colors.purple.shade600,
      'HTTPS' => Colors.teal.shade600,
      'HTTP' => Colors.indigo.shade500,
      _ => Colors.blue.shade600,
    };

    final IconData actionIcon = switch (log.action.toLowerCase()) {
      'upload' => Icons.cloud_upload_outlined,
      'download' => Icons.cloud_download_outlined,
      'delete' => Icons.delete_outline_rounded,
      'mkdir' => Icons.create_new_folder_outlined,
      'rename' => Icons.drive_file_rename_outline,
      'login' => Icons.login_rounded,
      'failed_login' => Icons.no_accounts_outlined,
      _ => Icons.sync_alt_rounded,
    };

    final timeStr = DateFormat('MMM d, HH:mm').format(log.timestamp);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Action icon
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: protocolColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(actionIcon, size: 18, color: protocolColor),
                ),
                const SizedBox(width: 10),
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            log.action.toUpperCase(),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 6),
                          // Protocol badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: protocolColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: protocolColor.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Text(
                              log.protocol,
                              style: TextStyle(
                                color: protocolColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          const Spacer(),
                          // Result badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: resultColor.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: resultColor.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Text(
                              log.result.toUpperCase(),
                              style: TextStyle(
                                color: resultColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        log.username,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (log.filePath != null && log.filePath!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant.withValues(
                    alpha: 0.5,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  log.filePath!,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                if (log.clientIp != null && log.clientIp!.isNotEmpty)
                  Text(
                    log.clientIp!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                      fontFamily: 'monospace',
                    ),
                  ),
                const Spacer(),
                Icon(
                  Icons.access_time_rounded,
                  size: 11,
                  color: theme.colorScheme.outline,
                ),
                const SizedBox(width: 3),
                Text(
                  timeStr,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
