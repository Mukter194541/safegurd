import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart'; // Google Map widget
import 'package:geolocator/geolocator.dart'; // To get current GPS location
import 'package:geocoding/geocoding.dart';   // To convert coordinates → address

// This is the Map screen widget (stateful because location data changes)
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController; // Controller to control the Google Map
  LatLng? _currentPosition;            // Store current latitude & longitude
  String _currentAddress = "Fetching address...";     // User's readable address
  String _coordinates = "Fetching coordinates...";    // Raw latitude & longitude

  @override
  void initState() {
    super.initState();
    _getLocation(); // Automatically fetch location when screen opens
  }

  // Function to request permission and get location
  Future<void> _getLocation() async {
    // 1. Check if permission is granted
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      // Ask user for permission if denied
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() {
          _currentAddress = "Location permission denied";
          _coordinates = "Coordinates not available";
        });
        return; // Stop here if still denied
      }
    }

    if (permission == LocationPermission.deniedForever) {
      // User permanently denied location (must enable from settings)
      setState(() {
        _currentAddress =
        "Location permissions are permanently denied. Enable them from settings.";
        _coordinates = "Coordinates not available";
      });
      return;
    }

    // 2. Get current location (GPS)
    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    // Save latitude & longitude in _currentPosition
    _currentPosition = LatLng(position.latitude, position.longitude);

    // Save coordinates in string format
    _coordinates = "Lat: ${position.latitude}, Lng: ${position.longitude}";

    // 3. Convert coordinates → human-readable address
    final placemarks =
    await placemarkFromCoordinates(position.latitude, position.longitude);
    final place = placemarks[0]; // Take the first result
    _currentAddress = "${place.street}, ${place.locality}, ${place.country}";

    // Update UI
    setState(() {});

    // 4. Move Google Map camera to the user's location
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(_currentPosition!, 16),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title above the map
        const Text(
          "Location",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),

        // Map widget (takes 30% of screen height)
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.3,
          child: _currentPosition == null
              ? const Center(child: CircularProgressIndicator()) // Show loader until location found
              : GoogleMap(
            onMapCreated: (controller) => _mapController = controller,
            initialCameraPosition: CameraPosition(
              target: _currentPosition!, // Start at current location
              zoom: 16,
            ),
            markers: {
              Marker(
                markerId: const MarkerId("currentLocation"),
                position: _currentPosition!,
                infoWindow: const InfoWindow(title: "Your Location"),
              ),
            },
            myLocationEnabled: true,      // Show blue dot
            myLocationButtonEnabled: true, // Show "my location" button
          ),
        ),

        // Show coordinates
        Container(
          width: double.infinity,
          child: Text(
            _coordinates,
            style: const TextStyle(fontSize: 14),
          ),
        ),

        // Show human-readable address
        Container(
          width: double.infinity,
          child: Text(
            _currentAddress,
            style: const TextStyle(fontSize: 14),
          ),
        ),

        // Empty space filler
        const Expanded(
          child: Center(
            child: Text(""),
          ),
        ),
      ],
    );
  }
}
