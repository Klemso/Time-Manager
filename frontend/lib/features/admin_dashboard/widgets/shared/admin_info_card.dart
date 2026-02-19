import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class AdminInfoCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading; 
  final Map<String, Widget> infos;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onAddMembers; 
  final List<PopupMenuEntry<String>>? moreActions;
  final Function(String)? onMoreActionSelected;

  const AdminInfoCard({
    Key? key,
    required this.title,
    this.subtitle,
    this.leading,
    required this.infos,
    this.onEdit,
    this.onDelete,
    this.onAddMembers,
    this.moreActions,
    this.onMoreActionSelected,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: 20),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A2E),
                          letterSpacing: -0.5,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onEdit != null || onAddMembers != null || onDelete != null || moreActions != null)
                  _buildActionMenu(),
              ],
            ),
            
            const SizedBox(height: 24),
            
            Container(
              height: 1,
              color: Colors.grey.shade100,
            ),
            
            const SizedBox(height: 24),
            
            _buildInfoGrid(infos),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoGrid(Map<String, Widget> infos) {
    final entries = infos.entries.where((e) => e.key.isNotEmpty).toList();
    
    if (entries.isEmpty) return const SizedBox.shrink();
    
    return Wrap(
      spacing: 32,
      runSpacing: 20,
      children: entries.map((entry) {
        return _buildInfoItem(entry.key, entry.value);
      }).toList(),
    );
  }

  Widget _buildInfoItem(String label, Widget value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Colors.grey[400],
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        value,
      ],
    );
  }

  Widget _buildActionMenu() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: PopupMenuButton<String>(
        icon: Icon(Icons.more_horiz, color: Colors.grey[600], size: 20),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 8,
        itemBuilder: (context) {
          final items = <PopupMenuEntry<String>>[];
          
          if (onEdit != null) {
            items.add(
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18, color: Colors.grey[700]),
                    const SizedBox(width: 12),
                    const Text('Modifier', style: TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            );
          }

          if (onAddMembers != null) {
            items.add(
              PopupMenuItem(
                value: 'add_members',
                child: Row(
                  children: [
                    Icon(Icons.person_add_outlined, size: 18, color: Colors.grey[700]),
                    const SizedBox(width: 12),
                    const Text('Ajouter membres', style: TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            );
          }
          
          if (moreActions != null) {
            items.addAll(moreActions!);
          }
          
          if (onDelete != null) {
            if (items.isNotEmpty) items.add(const PopupMenuDivider());
            items.add(
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, size: 18, color: AppTheme.errorColor),
                    SizedBox(width: 12),
                    Text('Supprimer', style: TextStyle(fontSize: 14, color: AppTheme.errorColor)),
                  ],
                ),
              ),
            );
          }
          
          return items;
        },
        onSelected: (value) {
          switch (value) {
            case 'edit':
              onEdit?.call();
              break;
            case 'add_members':
              onAddMembers?.call();
              break;
            case 'delete':
              onDelete?.call();
              break;
            default:
              onMoreActionSelected?.call(value);
          }
        },
      ),
    );
  }
}