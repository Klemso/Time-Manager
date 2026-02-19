import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppPagination extends StatelessWidget {
  final int currentPage;
  final int totalItems;
  final int pageSize;
  final Function(int) onPageChanged;
  final Function(int) onPageSizeChanged;
  final List<int> pageSizeOptions;

  const AppPagination({
    Key? key,
    required this.currentPage,
    required this.totalItems,
    required this.pageSize,
    required this.onPageChanged,
    required this.onPageSizeChanged,
    this.pageSizeOptions = const [5, 10, 25, 50],
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final totalPages = (totalItems / pageSize).ceil();
    final displayPage = totalPages == 0 ? 1 : currentPage + 1;
    final maxPages = totalPages == 0 ? 1 : totalPages;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text("Lignes : ",
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.dividerColor),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: pageSizeOptions.contains(pageSize)
                        ? pageSize
                        : pageSizeOptions.first,
                    isDense: true,
                    items: pageSizeOptions
                        .map((p) =>
                            DropdownMenuItem(value: p, child: Text('$p')))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) onPageSizeChanged(val);
                    },
                  ),
                ),
              ),
            ],
          ),

          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed:
                    currentPage > 0 ? () => onPageChanged(currentPage - 1) : null,
                color: AppTheme.primaryColor,
                disabledColor: Colors.grey[300],
              ),
              Text(
                'Page $displayPage / $maxPages',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: (currentPage + 1) < totalPages
                    ? () => onPageChanged(currentPage + 1)
                    : null,
                color: AppTheme.primaryColor,
                disabledColor: Colors.grey[300],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
