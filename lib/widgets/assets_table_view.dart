import 'package:flutter/material.dart';
import '../models/asset_model.dart';
import '../utils/platform_utils.dart';

class AssetsTableView extends StatelessWidget {
  final List<Asset> assets;
  final VoidCallback onRefresh;
  final Function(Asset) onEdit;
  final Function(Asset) onAddTask;
  final Function(String) onDelete;
  final String? sortByColumn;
  final bool? sortAscending;
  final Function(String)? onSortColumnChanged;

  const AssetsTableView({
    super.key,
    required this.assets,
    required this.onRefresh,
    required this.onEdit,
    required this.onAddTask,
    required this.onDelete,
    this.sortByColumn,
    this.sortAscending,
    this.onSortColumnChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width:
            MediaQuery.of(context).size.width > 1200
                ? null
                : MediaQuery.of(context).size.width * 3,
        child: DataTable(
          headingRowColor: WidgetStatePropertyAll(
            const Color(0xFF1A237E).withOpacity(0.1),
          ),
          dataRowMinHeight: 22,
          dataRowMaxHeight: 45,
          horizontalMargin: 10,
          columnSpacing: 15,
          columns: [
            DataColumn(label: _buildColumnHeader('Asset ID')),
            DataColumn(label: _buildColumnHeader('Asset Name')),
            DataColumn(label: _buildColumnHeader('Owners')),
            DataColumn(label: _buildColumnHeader('Status')),
            DataColumn(label: _buildColumnHeader('Kirtan Name')),
            DataColumn(label: _buildColumnHeader('Kirtan Code')),
            DataColumn(label: _buildColumnHeader('Artist')),
            DataColumn(label: _buildColumnHeader('Locations')),
            DataColumn(label: _buildColumnHeader('Priority')),
            DataColumn(label: _buildColumnHeader('QC Status')),
            DataColumn(label: _buildColumnHeader('Date')),
            DataColumn(label: _buildColumnHeader('Asset Type')),
            DataColumn(label: _buildColumnHeader('Task ID')),
            DataColumn(label: _buildColumnHeader('Created At')),
            DataColumn(label: _buildColumnHeader('Updated At')),
            DataColumn(label: _buildColumnHeader('Published Status')),
            DataColumn(label: _buildColumnHeader('Actions')),
          ],
          rows:
              assets
                  .asMap()
                  .entries
                  .map(
                    (entry) => _buildDataRow(entry.key, entry.value, context),
                  )
                  .toList(),
        ),
      ),
    );
  }

  Widget _buildColumnHeader(String text) {
    final columnKey = _textToCamelCase(text);
    final isSorted = sortByColumn == columnKey;
    final sortIcon =
        isSorted
            ? (sortAscending ?? true)
                ? '▲'
                : '▼'
            : '⇅';

    return Tooltip(
      message: text,
      child: GestureDetector(
        onTap:
            onSortColumnChanged != null
                ? () => onSortColumnChanged!(columnKey)
                : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  fontWeight: isSorted ? FontWeight.bold : FontWeight.w600,
                  fontSize: 14,
                  color:
                      isSorted
                          ? const Color(0xFF1565C0)
                          : const Color(0xFF1A237E),
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onSortColumnChanged != null)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  sortIcon,
                  style: TextStyle(
                    fontSize: 12,
                    color: isSorted ? const Color(0xFF1565C0) : Colors.grey,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _textToCamelCase(String text) {
    final words = text.split(' ');
    if (words.isEmpty) return '';
    final firstWord = words[0].toLowerCase();
    final restWords = words
        .sublist(1)
        .map((word) => word[0].toUpperCase() + word.substring(1).toLowerCase());
    return firstWord + restWords.join();
  }

  DataRow _buildDataRow(int index, Asset asset, BuildContext context) {
    const Color navyColor = Color(0xFF1A237E);
    final backgroundColor =
        index.isEven ? Colors.white : const Color(0xFFF5F5F5);

    return DataRow(
      color: WidgetStatePropertyAll(backgroundColor),
      cells: [
        DataCell(_buildCellContent('#${asset.assetId}')),
        DataCell(_buildCellContent(asset.assetName ?? '-')),
        DataCell(_buildCellContent(asset.editors ?? '-')),
        DataCell(_buildStatusBadge(asset.assetStatus ?? '-')),
        DataCell(_buildCellContent(asset.kirtanName ?? '-')),
        DataCell(_buildCellContent(asset.kirtanCode ?? '-')),
        DataCell(_buildCellContent(asset.artist ?? '-')),
        DataCell(_buildCellContent(asset.locations ?? '-')),
        DataCell(_buildPriorityBadge(asset.priority ?? '-')),
        DataCell(_buildQCStatusBadge(asset.qcStatus ?? '-')),
        DataCell(_buildCellContent(formatDate(asset.date))),
        DataCell(_buildTypeBadge(asset.assetType ?? '-')),
        DataCell(_buildCellContent(asset.taskId ?? '-')),
        DataCell(_buildCellContent(formatDateTime(asset.createdAt))),
        DataCell(_buildCellContent(formatDateTime(asset.updatedAt))),
        DataCell(_buildPublishedBadge(asset.publishedStatus ?? '-')),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tooltip(
                message: 'Edit',
                child: IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue, size: 16),
                  onPressed: () => onEdit(asset),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(4),
                ),
              ),
              Tooltip(
                message: 'Add Task',
                child: IconButton(
                  icon: const Icon(
                    Icons.add_task,
                    color: Colors.green,
                    size: 16,
                  ),
                  onPressed: () => onAddTask(asset),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(4),
                ),
              ),
              Tooltip(
                message: 'Delete',
                child: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red, size: 16),
                  onPressed: () => onDelete(asset.assetId.toString()),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(4),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCellContent(String text) {
    return Tooltip(
      message: text,
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor = Colors.grey.shade200;
    Color textColor = Colors.grey.shade800;

    if (status.toLowerCase().contains('approved')) {
      bgColor = Colors.green.shade100;
      textColor = Colors.green.shade900;
    } else if (status.toLowerCase().contains('rejected')) {
      bgColor = Colors.red.shade100;
      textColor = Colors.red.shade900;
    } else if (status.toLowerCase().contains('pending')) {
      bgColor = Colors.orange.shade100;
      textColor = Colors.orange.shade900;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildPriorityBadge(String priority) {
    Color bgColor = Colors.grey.shade200;
    Color textColor = Colors.grey.shade800;

    if (priority.toLowerCase().contains('high')) {
      bgColor = Colors.red.shade100;
      textColor = Colors.red.shade900;
    } else if (priority.toLowerCase().contains('medium')) {
      bgColor = Colors.orange.shade100;
      textColor = Colors.orange.shade900;
    } else if (priority.toLowerCase().contains('low')) {
      bgColor = Colors.green.shade100;
      textColor = Colors.green.shade900;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        priority,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildQCStatusBadge(String qcStatus) {
    Color bgColor = Colors.grey.shade200;
    Color textColor = Colors.grey.shade800;

    if (qcStatus.toLowerCase().contains('pass')) {
      bgColor = Colors.green.shade100;
      textColor = Colors.green.shade900;
    } else if (qcStatus.toLowerCase().contains('fail')) {
      bgColor = Colors.red.shade100;
      textColor = Colors.red.shade900;
    } else if (qcStatus.toLowerCase().contains('review')) {
      bgColor = Colors.blue.shade100;
      textColor = Colors.blue.shade900;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        qcStatus,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildTypeBadge(String type) {
    Color bgColor = Colors.blue.shade100;
    Color textColor = Colors.blue.shade900;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        type,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildPublishedBadge(String status) {
    final isPublished =
        status.toLowerCase().contains('published') ||
        status.toLowerCase().contains('yes') ||
        status.toLowerCase().contains('true');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isPublished ? Colors.green.shade100 : Colors.orange.shade100,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isPublished ? Colors.green.shade900 : Colors.orange.shade900,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
