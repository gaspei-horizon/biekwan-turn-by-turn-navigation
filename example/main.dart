import 'dart:async';

import 'package:biekwan_turn_by_turn_navigation/biekwan_turn_by_turn_navigation.dart';

void main() async {
  print('🚀 Starting Biekwan Navigation...');
  
  // Get the singleton instance
  final socketManager = SocketConnectionManager.instance;
  
  // Initialize connection with your server details
  final connected = await socketManager.initializeConnection(
    token: '', // replace with your access token
    biekwanServerUrl: '',//replace with server url
    initialChannel: '1',
  );
  
  if (connected) {
    print('✅ Successfully connected and authenticated!');
    print('📡 Main channel: ${socketManager.mainChannel}');
  } else {
    print('❌ Failed to connect');
    return;
  }

  // Create a trip with pickup and destination (pickup-destination type)
  /** create trip
  final pickup = TripLocation(
    city: 'Accra',
    region: 'Greater Accra',
    place: 'Pentecost University',
    latitude: 5.6263,
    longitude: -0.2741,
  );

  final destination = TripLocation(
    city: 'Accra',
    region: 'Greater Accra',
    place: 'Lapaz',
    latitude: 5.6095,
    longitude: -0.25075,
  );

  final tripResult = await socketManager.createTrip(
    tripId: 'trip1234567890',
    pickup: pickup,
    destination: destination,
    codec: TripCodec.pickup, // Starting at pickup location
  );

  if (tripResult != null) {
    print('Trip with pickup created successfully: $tripResult');
  }
      **/
  
//   // Example: Create a destination-only trip (no pickup)
//   final destinationOnlyTrip = await socketManager.createTrip(
//     tripId: 'trip_124',
//     destination: destination,
//     // pickup is null - automatically becomes "destination-only" type
//     // codec automatically becomes TripCodec.destination
//   );
  
//   if (destinationOnlyTrip != null) {
//     print('Destination-only trip created successfully: $destinationOnlyTrip');
//   }

//   // Update the trip (e.g., when driver reaches pickup and starts going to destination)
//   await Future.delayed(Duration(seconds: 10)); // Simulate pickup
  
//   final updateResult = await socketManager.updateTripCodec(
//     tripId: 'trip_123',
//     codec: TripCodec.destination, // Now going to destination
//   );
  
//   if (updateResult != null) {
//     print('Trip updated to destination mode: $updateResult');
//   }




  Timer.periodic(Duration(seconds: 10), (timer) {
    // Example: Save location data
    final locationData = {
      'latitude': 5.62278,
      'longitude': -0.27873,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'speed': 25.5,
      'rotation': 180.0,
      'tripId':'trip1234567890'
      //'tripId':'trip1234567'
    };

    socketManager.biekwanSaveLocation(locationData);
  });

  // Listen to trip routes with typed response
  socketManager.listenToTripRoute(
    tripId: 'trip1234567890',
    onRouteData: (routingResponse) {

      print('Received routing update data ${routingResponse.toJson()}');


      // Access typed routing data
      print('Current speed: ${routingResponse.speed} km/h');
      print('Estimated Distance : ${routingResponse.totalDistance}m');
      print('Estimated Time Of Arrival : ${routingResponse.totalTime}s');

      // Handle closest point information
      final closest = routingResponse.closest;
      print('Closest point: ${closest?.lat}, ${closest?.lng} (${closest?.distance}m away)');

      final tripRoutes = routingResponse.reducedPolyline;
      print('------ trip routes');
    },
  );


  // The connection will automatically reconnect forever if it gets disconnected
  print('🎯 Socket connection initialized with infinite reconnection');
  print('✨ Example completed successfully - connection remains active');
}

void handleRoutingData(Map<String, dynamic> data) {
  print('Handling routing data for trip: ${data['tripId']}');
  // Implement your routing logic here
}

void handleTrackerBroadcast(Map<String, dynamic> data) {
  print('Handling tracker broadcast for track: ${data['trackId']}');
  // Implement your tracker broadcast logic here
}

void updateNavigationUI(Routing routingResponse) {
  // Example function to update your navigation UI with typed data
  print('Updating navigation UI');
  
  // You would implement your actual UI updates here
  // For example:
  // - Update map with new polyline: routingResponse.reducedPolyline
  // - Show current speed: routingResponse.speed
  // - Display remaining distance: routingResponse.moreDetails.distanceOfRemainingPoli
  // - Update ETA: routingResponse.moreDetails.timeOfRemainingPoli
  // - Show closest point on route: routingResponse.closest
  // - Display tracker information: routingResponse.trackers
}
//
// void updateNavigationStep(RouteStep routeStep) {
//   // Example function to update UI with individual navigation step
//   print('Navigation Step: ${routeStep.htmlInstructions}');
//   print('Maneuver: ${routeStep.maneuver}');
//   print('Distance: ${routeStep.distance.text}');
//   print('Duration: ${routeStep.duration.text}');
//
//   // You would implement your actual step UI updates here
//   // For example:
//   // - Show instruction text: routeStep.htmlInstructions
//   // - Display maneuver icon: routeStep.maneuver
//   // - Update distance to next turn: routeStep.distance
//   // - Show time to next turn: routeStep.duration
//   // - Draw polyline for this step: routeStep.polyline.points
//   // - Play voice instruction based on maneuver type
// }
