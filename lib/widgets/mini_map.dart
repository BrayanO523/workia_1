import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// A reusable widget that displays a static map using the
/// OpenStreetMap static map service.  It optionally shows a
/// marker at the provided latitude and longitude and includes a
/// link to open the location in the default maps app.
///
/// This widget does not require any API keys.  When using it
/// you must ensure the attribution text remains visible to
/// comply with the OpenStreetMap license.
class MiniMap extends StatelessWidget {
  const MiniMap({
    super.key,
    required this.lat,
    required this.lng,
    this.zoom = 14,
    this.width = 600,
    this.height = 300,
    this.radius = 16,
  });

  /// Latitude of the point to display on the map.
  final double lat;

  /// Longitude of the point to display on the map.
  final double lng;

  /// Zoom level for the static map.  Higher values show more
  /// detail but cover a smaller area.
  final int zoom;

  /// Requested width in pixels for the static map.  Note that
  /// OpenStreetMap static maps impose a maximum dimension of 1000
  /// pixels per side.  The default is 600.
  final int width;

  /// Requested height in pixels for the static map.  The default
  /// is 300.
  final int height;

  /// Border radius for rounding the corners of the map image.
  final double radius;

  @override
  Widget build(BuildContext context) {
    // Construct the URL for the static map.  See
    // https://wiki.openstreetmap.org/wiki/Static_map_images for
    // details on the query parameters.
    final staticUrl =
        'https://staticmap.openstreetmap.de/staticmap.php?center=$lat,$lng'
        '&zoom=$zoom&size=${width}x$height&markers=$lat,$lng,lightblue1';
    final googleMapsUrl =
        Uri.parse('https://maps.google.com/?q=$lat,$lng');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Image.network(
            staticUrl,
            width: double.infinity,
            height: height.toDouble(),
            fit: BoxFit.cover,
            // Provide a graceful fallback if the static map cannot be
            // loaded (e.g. due to lack of internet access).  When an
            // error occurs we display a placeholder with a map icon.
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: double.infinity,
                height: height.toDouble(),
                color: Colors.grey.shade300,
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.map, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('Mapa no disponible'),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              '© OpenStreetMap contributors',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () async {
                // Launch the Google Maps URL in an external app.
                if (await canLaunchUrl(googleMapsUrl)) {
                  await launchUrl(googleMapsUrl,
                      mode: LaunchMode.externalApplication);
                }
              },
              icon: const Icon(Icons.map),
              label: const Text('Abrir en Maps'),
            ),
          ],
        ),
      ],
    );
  }
}