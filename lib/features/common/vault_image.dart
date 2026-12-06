import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/data/vault/file_vault_storage.dart';
import 'package:material_ui/material_ui.dart';

/// Image stored in the vault (`_assets/...`), decoded at display size so a
/// large photo costs only a thumbnail's memory.
class VaultImage extends ConsumerWidget {
  const new(this.path, {super.key, this.fit = BoxFit.cover, this.height});

  final String path;
  final BoxFit fit;
  final double? height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storage = ref.watch(vaultServiceProvider).value?.storage;
    if (storage is! FileVaultStorage) return SizedBox(height: height);
    final width = MediaQuery.sizeOf(context).width;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return Image.file(
      File('${storage.root.path}/$path'),
      fit: fit,
      height: height,
      width: double.infinity,
      cacheWidth: (width * ratio).round(),
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => SizedBox(height: height),
    );
  }
}
