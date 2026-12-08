import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/bencao_models.dart';
import '../services/app_state.dart';
import '../services/bencao_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/reading_settings_sheet.dart';
import 'front_matter_screen.dart';
import 'herb_detail_screen.dart';

const String kAppVersion = 'v1.2.0';
const String kGithubRepoUrl =
    'https://github.com/ProcooTR/bencao-yaoxing-huijie';
const String kContactEmail = 'raymond_thai@qq.com';

class MineScreen extends StatelessWidget {
  const MineScreen({
    super.key,
    required this.repository,
    required this.appState,
  });

  final BencaoRepository repository;
  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final palette = context.palette;
        final meta = repository.data.meta;
        final favorites = appState.favoriteIds
            .map(repository.getHerbById)
            .whereType<Herb>()
            .toList();
        final history = appState.historyIds
            .map(repository.getHerbById)
            .whereType<Herb>()
            .toList();

        return Scaffold(
          appBar: AppBar(title: const Text('典藏与设置')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 30),
            children: [
              // Book summary banner
              Card(
                color: palette.subtleCardBg,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: palette.cinnabar,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              '纯离线典藏版',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'v1.0.0',
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.inkMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '《${meta.title}》',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: palette.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '收录 ${meta.totalHerbs} 味常用中药 · ${meta.totalCategories} 大功效分类 · ${meta.totalCoreClassicalBooks} 部历代本草古籍',
                        style: TextStyle(
                          fontSize: 13,
                          color: palette.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Favorites section
              _sectionTitle(
                context,
                title: '我的收藏',
                count: favorites.length,
                palette: palette,
              ),
              if (favorites.isEmpty)
                _emptyHintCard('尚未收藏药材，可在中药详情页右上角点击书签收藏', palette)
              else
                _herbChipWrapCard(context, favorites, palette),

              const SizedBox(height: 14),

              // Recent History
              Row(
                children: [
                  _sectionTitle(
                    context,
                    title: '最近浏览',
                    count: history.length,
                    palette: palette,
                  ),
                  const Spacer(),
                  if (history.isNotEmpty)
                    TextButton(
                      onPressed: appState.clearHistory,
                      child: Text(
                        '清空记录',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: palette.inkMuted,
                        ),
                      ),
                    ),
                ],
              ),
              if (history.isEmpty)
                _emptyHintCard('暂无浏览记录', palette)
              else
                _herbChipWrapCard(
                  context,
                  history.take(24).toList(),
                  palette,
                ),

              const SizedBox(height: 16),

              // Front matter: 序 & 前言
              Text(
                '原书卷首',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    for (int i = 0;
                        i < repository.data.frontMatter.length;
                        i++) ...[
                      if (i > 0) const Divider(indent: 16, endIndent: 16),
                      ListTile(
                        leading: Icon(
                          Icons.history_edu_rounded,
                          color: palette.cinnabar,
                        ),
                        title: Text(
                          repository.data.frontMatter[i].title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: palette.inkPrimary,
                          ),
                        ),
                        subtitle: Text(
                          repository.data.frontMatter[i].subtitle,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: palette.inkMuted,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: palette.inkMuted,
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => FrontMatterScreen(
                                section: repository.data.frontMatter[i],
                                appState: appState,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Reading settings
              Text(
                '阅读与显示',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.text_fields_rounded,
                        color: palette.jade,
                      ),
                      title: const Text('正文字号大小'),
                      subtitle: Text('当前：${appState.fontSize.label}'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: palette.inkMuted,
                      ),
                      onTap: () => showReadingSettingsSheet(context, appState),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    SwitchListTile(
                      secondary: Icon(
                        appState.isDarkMode
                            ? Icons.nightlight_rounded
                            : Icons.wb_sunny_outlined,
                        color: palette.cinnabar,
                      ),
                      title: const Text('墨纸深色模式'),
                      subtitle: Text(
                        appState.isDarkMode ? '夜间护眼深色已开启' : '日间宣纸护眼模式',
                      ),
                      value: appState.isDarkMode,
                      onChanged: appState.setDarkMode,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // About section
              Text(
                '关于',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.menu_book_rounded,
                            size: 20,
                            color: palette.cinnabar,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '本app根据马子密、傅延龄主编的《历代本草药性汇解》整理',
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.55,
                                color: palette.inkPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.verified_outlined,
                        color: palette.jade,
                        size: 20,
                      ),
                      title: const Text('版本号'),
                      trailing: Text(
                        kAppVersion,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: palette.inkSecondary,
                        ),
                      ),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.person_outline_rounded,
                        color: palette.jade,
                        size: 20,
                      ),
                      title: const Text('app制作者'),
                      trailing: Text(
                        '朔寅',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: palette.inkSecondary,
                        ),
                      ),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.code_rounded,
                        color: palette.cinnabar,
                        size: 20,
                      ),
                      title: const Text('github项目地址'),
                      subtitle: Text(
                        kGithubRepoUrl,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: palette.inkSecondary,
                        ),
                      ),
                      trailing: Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: palette.inkMuted,
                      ),
                      onTap: () => _copyValue(
                        context,
                        kGithubRepoUrl,
                        'GitHub 项目地址',
                      ),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.mail_outline_rounded,
                        color: palette.cinnabar,
                        size: 20,
                      ),
                      title: const Text('联系方式'),
                      subtitle: Text(
                        kContactEmail,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: palette.inkSecondary,
                        ),
                      ),
                      trailing: Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: palette.inkMuted,
                      ),
                      onTap: () => _copyValue(
                        context,
                        kContactEmail,
                        '联系方式',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  void _copyValue(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已复制$label'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _sectionTitle(
    BuildContext context, {
    required String title,
    required int count,
    required BencaoPalette palette,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: palette.inkPrimary,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '($count)',
            style: TextStyle(fontSize: 12.5, color: palette.inkMuted),
          ),
        ],
      ),
    );
  }

  Widget _emptyHintCard(String text, BencaoPalette palette) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          text,
          style: TextStyle(fontSize: 13, color: palette.inkMuted),
        ),
      ),
    );
  }

  Widget _herbChipWrapCard(
    BuildContext context,
    List<Herb> herbs,
    BencaoPalette palette,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: herbs.map((h) {
            return ActionChip(
              label: Text(
                h.name,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
              backgroundColor: palette.subtleCardBg,
              side: BorderSide(color: palette.border),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => HerbDetailScreen(
                      herb: h,
                      repository: repository,
                      appState: appState,
                    ),
                  ),
                );
              },
            );
          }).toList(),
        ),
      ),
    );
  }
}
