import 'package:flutter/material.dart';

import '../../domain/marketplace.dart';

class ListingCard extends StatelessWidget {
  const ListingCard(this.item, {super.key});
  final Listing item;
  @override
  Widget build(BuildContext context) {
    const fallback = Icon(Icons.photo_outlined, size: 36);
    return Card(
      elevation: 0,
      color: Colors.white.withValues(alpha: .78),
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox.square(
                dimension: 84,
                child: item.image == null
                    ? fallback
                    : Image.network(
                        item.image!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => fallback,
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    item.price,
                    style: const TextStyle(
                      color: Color(0xff007e73),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (item.location case final String location)
                    Text(
                      location,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
