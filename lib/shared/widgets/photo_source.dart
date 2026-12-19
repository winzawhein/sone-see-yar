import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/services/taps.dart';
import '../../l10n/strings.dart';
import 'glass_background.dart';
import 'glass/glass_buttons.dart';

Future<ImageSource?> choosePhotoSource(BuildContext context) =>
    showModalBottomSheet<ImageSource>(
      context: context,
      useSafeArea: true,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => SizedBox(
        height: 178 + MediaQuery.paddingOf(context).bottom,
        child: GlassBackground(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GlassPrimaryButton(
                    auth: false,
                    icon: Icons.camera_alt_outlined,
                    label: context.tr('Take photo', 'ဓာတ်ပုံရိုက်ရန်'),
                    onPressed: () => Navigator.pop(context, ImageSource.camera),
                  ),
                  const SizedBox(height: 6),
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined),
                    title: Text(
                      context.tr('Choose from gallery', 'ဓာတ်ပုံရွေးရန်'),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: tap(
                      () => Navigator.pop(context, ImageSource.gallery),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
