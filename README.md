# Biekwan Turn-by-Turn Navigation

A Dart library for real-time turn-by-turn navigation with persistent Socket.IO connections and comprehensive trip management.

## Overview

Biekwan is a real-time navigation tool designed to provide efficient, turn-by-turn navigation for your applications. By leveraging advanced algorithms, Biekwan delivers live routing and trip updates, significantly reducing the need for frequent Google Maps rerouting calls.

### Key Benefits

- **Optimizes application performance** by minimizing Google Maps API calls
- **Reduces Google API costs** through intelligent routing algorithms
- **Provides real-time, turn-by-turn navigation updates** with live data streaming
- **Easy integration** with multiple programming languages
- **Persistent connections** that survive network interruptions

## Features

- **Persistent Socket.IO Connection**: Infinite reconnection capabilities with automatic listener restoration
- **Trip Management**: Create pickup-destination or destination-only trips via REST API
- **Real-time Routing**: Listen to live routing updates with typed response data
- **Location Tracking**: Send location data to the server for real-time tracking
- **Type Safety**: Comprehensive data models for all API responses
- **Singleton Pattern**: Single connection instance across your entire application
- **Automatic Reconnection**: All registered listeners are automatically restored after reconnection

## Getting Started

### 1. Create a Biekwan Account

Visit the [Biekwan Dashboard](https://biekwan.gaspei.com/) and sign up for an account.

### 2. Obtain Your Biekwan Token

After logging in, generate your API token from the dashboard. This token is required for authenticating your real-time connection.

### 3. Add Your Google API Key

In the dashboard, add your Google API key to enable map and routing features.

### 4. Installation

Add this package to your `pubspec.yaml`:

```yaml
dependencies:
  biekwan_turn_by_turn_navigation: ^1.0.0
```

### Prerequisites

- Dart SDK 2.17.0 or higher
- Active Biekwan account with valid API token
- Google Maps API key configured in your Biekwan dashboard

## Usage

### Basic Setup

```dart
import 'package:biekwan_turn_by_turn_navigation/biekwan_turn_by_turn_navigation.dart';

void main() async {
  // Get the singleton instance
  final socketManager = SocketConnectionManager.instance;
  
  // Initialize connection
  final connected = await socketManager.initializeConnection(
    token: 'your_access_token',
    biekwanServerUrl: 'https://your-server.com',
    initialChannel: '1',
  );
  
  if (connected) {
    print('✅ Successfully connected and authenticated!');
    print('📡 Main channel: ${socketManager.mainChannel}');
  } else {
    print('❌ Failed to connect');
    return;
  }
}
```

### Creating Trips

#### Pickup-Destination Trip

```dart
// Create locations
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

// Create trip with pickup and destination
final tripResult = await socketManager.createTrip(
  tripId: 'trip_123',
  pickup: pickup,
  destination: destination,
  codec: TripCodec.pickup, // Starting at pickup location
);

if (tripResult != null) {
  print('Trip created successfully: $tripResult');
}
```

#### Destination-Only Trip

```dart
// Create destination-only trip (no pickup)
final destinationOnlyTrip = await socketManager.createTrip(
  tripId: 'trip_124',
  destination: destination,
  // pickup is null - automatically becomes "destination-only" type
  // codec automatically becomes TripCodec.destination
);
```

### Listening to Routing Updates

```dart
// Listen to real-time routing updates
socketManager.listenToTripRoute(
  tripId: 'trip_123',
  onRouteData: (routingResponse) {
    // Access typed routing data
    print('Current speed: ${routingResponse.speed} km/h');
    print('Total distance: ${routingResponse.totalDistance}m');
    print('Total time: ${routingResponse.totalTime}s');
    print('Remaining distance: ${routingResponse.moreDetails?.distanceOfRemainingPoli}m');
    print('Remaining time: ${routingResponse.moreDetails?.timeOfRemainingPoli}s');
    
    // Handle closest point information
    final closest = routingResponse.closest;
    if (closest != null) {
      print('Closest point: ${closest.lat}, ${closest.lng} (${closest.distance}m away)');
    }
    
    // Access route steps for turn-by-turn instructions
    final steps = routingResponse.steps;
    if (steps != null && steps.isNotEmpty) {
      final nextStep = steps.first;
      print('Next instruction: ${nextStep.htmlInstructions}');
      print('Maneuver: ${nextStep.maneuver}');
      print('Distance to next turn: ${nextStep.distance?.text}');
    }
  },
);
```

### Updating Trip Status

```dart
// Update trip codec (e.g., when driver reaches pickup and starts going to destination)
final updateResult = await socketManager.updateTripCodec(
  tripId: 'trip_123',
  codec: TripCodec.destination, // Now going to destination
);

if (updateResult != null) {
  print('Trip updated to destination mode: $updateResult');
}
```

### Sending Location Data

```dart
// Send location updates
Timer.periodic(Duration(seconds: 10), (timer) {
  final locationData = {
    'latitude': 5.62278,
    'longitude': -0.27873,
    'timestamp': DateTime.now().millisecondsSinceEpoch,
    'speed': 25.5,
    'rotation': 180.0,
    'tripId': 'trip_123'
  };

  socketManager.biekwanSaveLocation(locationData);
});
```

### Managing Listeners

```dart
// Stop listening to a specific trip
socketManager.stopListeningToTripRoute('trip_123');

// Stop all trip route listeners
socketManager.stopAllTripRouteListeners();

// Get list of active trip listeners
final activeListeners = socketManager.activeTripListeners;
print('Active listeners: $activeListeners');
```

### Connection Management

```dart
// Check connection status
if (socketManager.isConnected) {
  print('Socket is connected');
}

// Listen to custom events (persists through reconnections)
socketManager.on('custom_event', (data) {
  print('Received custom event: $data');
});

// Emit custom events
socketManager.emit('my_event', {'message': 'Hello Server'});

// Disconnect (if needed)
await socketManager.disconnect();
```

## Data Models

### TripLocation

```dart
final location = TripLocation(
  city: 'Accra',
  region: 'Greater Accra',
  place: 'Landmark Name',
  latitude: 5.6263,
  longitude: -0.2741,
);
```

### TripCodec Enum

```dart
enum TripCodec {
  pickup,      // Going to pickup location
  destination, // Going to destination
}
```

### Routing Response

The `Routing` class provides comprehensive navigation data with these key fields:

#### Key Response Fields

| Field | Description |
|-------|-------------|
| `reducedPolyline` | Array of `{lat, lng}` points representing the real-time polyline from current location to destination |
| `totalDistance` | Total estimated distance (in metres) remaining to destination |
| `totalTime` | Estimated time of arrival (ETA, in seconds) to reach destination |
| `trackers` | Array of tracker objects representing points of interest along the route |

#### Additional Fields

- `speed`: Current speed in km/h
- `closest`: Closest point on route with coordinates and distance
- `moreDetails`: Additional route information including remaining distance and time
- `steps`: Turn-by-turn navigation instructions

#### Practical Usage

- **To draw the live route on your map**: Use the `reducedPolyline` array
- **To show the remaining distance to the user**: Display the `totalDistance` value
- **To show the ETA**: Display the `totalTime` value
- **To track other points (if any)**: Use the `trackers` array to show their distance and time from the main moving object

## Advanced Features

### Persistent Listeners

All listeners (both custom events and trip routing events) are automatically stored and re-established upon reconnection. This ensures continuous operation even if the connection is temporarily lost.

```dart
// These listeners will survive reconnections
socketManager.on('driver_location', handleDriverLocation);
socketManager.listenToTripRoute('trip_123', handleRouting);

// Connection lost and restored - listeners automatically re-registered
```

### Error Handling

```dart
try {
  final tripResult = await socketManager.createTrip(
    tripId: 'trip_123',
    destination: destination,
  );
  
  if (tripResult == null) {
    print('Failed to create trip');
  }
} catch (e) {
  print('Error creating trip: $e');
}
```

## Connection Configuration

The library supports infinite reconnection with the following default settings:

- **Reconnection**: Enabled with infinite attempts
- **Transport**: WebSocket only
- **Auto Connect**: Enabled
- **Persistent Listeners**: All listeners survive reconnections

## API Reference

### SocketConnectionManager

- `initializeConnection()`: Connect to server and perform handshake
- `createTrip()`: Create a new trip via REST API
- `updateTripCodec()`: Update trip status via REST API
- `listenToTripRoute()`: Listen to real-time routing events
- `stopListeningToTripRoute()`: Stop listening to specific trip
- `biekwanSaveLocation()`: Send location data to server
- `on()`: Listen to custom events (persistent)
- `off()`: Remove custom event listener
- `emit()`: Send custom events
- `disconnect()`: Disconnect from server
- `dispose()`: Clean up all resources

### Properties

- `isConnected`: Connection status
- `mainChannel`: Current main channel ID
- `activeTripListeners`: List of active trip listener IDs

## Examples

See the `/example` folder for comprehensive usage examples:

- `main.dart`: Basic usage and trip management
- `test_reconnection.dart`: Connection resilience testing
- `test_persistent_listeners.dart`: Listener persistence demonstration

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions and support, please contact the development team or open an issue on the project repository.