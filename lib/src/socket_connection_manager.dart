import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as IO;

import 'models.dart';

/// A singleton Socket.IO connection manager for turn-by-turn navigation
/// with infinite reconnection capabilities.
class SocketConnectionManager {
  static SocketConnectionManager? _instance;
  static final _lock = Object();
  
  IO.Socket? _socket;
  String? _mainChannel;
  String? _token;
  String? _biekwanServerUrl;
  
  /// Stream controller for live data events
  final _liveDataController = StreamController<Map<String, dynamic>>.broadcast();
  
  /// Stream controller for trip routing events
  final _routingController = StreamController<Map<String, dynamic>>.broadcast();
  
  /// Map to track active trip route listeners
  // Note: Trip route listeners are now handled directly via socket events, no stream subscriptions needed
  
  /// Map to store persistent socket listeners for reconnection
  final Map<String, Function(dynamic)> _persistentListeners = {};
  
  /// Map to store trip route callbacks for reconnection
  final Map<String, Function(Routing)> _tripRouteCallbacks = {};
  
  /// Completer for connection status
  Completer<bool>? _connectionCompleter;
  
  /// Private constructor
  SocketConnectionManager._internal();
  
  /// Get singleton instance
  static SocketConnectionManager get instance {
    if (_instance == null) {
      synchronized(_lock, () {
        _instance ??= SocketConnectionManager._internal();
      });
    }
    return _instance!;
  }
  
  /// Stream for receiving live data
  Stream<Map<String, dynamic>> get liveDataStream => _liveDataController.stream;
  
  /// Stream for receiving trip routing data
  Stream<Map<String, dynamic>> get routingStream => _routingController.stream;
  
  /// Get main channel
  String? get mainChannel => _mainChannel;
  
  /// Check if socket is connected
  bool get isConnected => _socket?.connected ?? false;
  
  /// Initialize and connect to Socket.IO server with infinite reconnection
  /// Returns a Future that completes when socket is connected and handshake is done
  Future<bool> initializeConnection({
    required String token,
    required String biekwanServerUrl,
    String initialChannel = "1",
  }) async {
    _token = token;
    _biekwanServerUrl = biekwanServerUrl;
    
    // Create a new completer for this connection attempt
    _connectionCompleter = Completer<bool>();
    
    // Disconnect existing connection if any
    await disconnect();
    
    print('$biekwanServerUrl/gaspei-realtime');
    
    // Configure Socket.IO client with infinite reconnection
    _socket = IO.io('$biekwanServerUrl/gaspei-realtime',
      IO.OptionBuilder()
        .setTransports(['websocket'])
        .enableReconnection()
        .enableAutoConnect()
        // .setReconnectionAttempts(-1) // Infinite attempts (-1)
        // .setReconnectionDelay(1000)
        // .setReconnectionDelayMax(5000)
        // .setTimeout(1000000000) // Very large timeout
        .build()
    );
    
    _setupEventHandlers(initialChannel);
    
    // Wait for connection and handshake to complete
    return await _connectionCompleter!.future;
  }
  
  /// Setup all socket event handlers
  void _setupEventHandlers(String initialChannel) {
    if (_socket == null) return;
    
                  // On successful connection
        _socket!.onConnect((_) {
          print('✅ Connected to Socket.IO server');
          developer.log('Connected to Socket.IO server', name: 'SocketManager');
          _performHandshake(initialChannel);
        });
      
              // Handle disconnection
        _socket!.onDisconnect((reason) {
          print('❌ Disconnected from server: $reason');
          print('🔄 Attempting to reconnect...');
          developer.log('Disconnected from server: $reason', name: 'SocketManager');
          _cleanupChannelListeners();
          
          // Complete with false if initial connection failed
          if (_connectionCompleter != null && !_connectionCompleter!.isCompleted) {
            _connectionCompleter!.complete(false);
          }
        });

        //reconnect
        _socket!.io.on('reconnect_attempt', (data){
          print('🔄 Reconnection attempt #$data');
          developer.log('Reconnection attempt #$data', name: 'SocketManager');
        });

        _socket!.io.on('reconnect_error', (data){
          print('⚠️ Reconnection error: $data');
        });

        _socket!.io.on('reconnect_failed', (data){
          print('💥 Reconnection failed after maximum attempts');
          _socket?.destroy();
        });
  }
  
  /// Perform handshake with server
  void _performHandshake(String initialChannel) {

    print('----initial handshake begins $_socket $_token');
    if (_socket == null || _token == null) return;
    
    final handshakeData = {
      "token": '$_token',
      "initial_channel": initialChannel
    };

    print('---- handshake data $handshakeData');
    
    _socket!.emit('/gaspei/partner/handshake', handshakeData);
    
    // Listen for initial channel response
    _socket!.on('1', (data) {
      print('-----handshake $data');
      developer.log('Initialization response: ${data?['mainChannel']}', name: 'SocketManager');
      _mainChannel = data?['mainChannel'];
      _setupLiveDataListener();

      // Listen for response
      _socket!.on(_mainChannel!, (responseData) {
        print('Location save response: $responseData');
      });
      
      // Complete the connection Future
      if (_connectionCompleter != null && !_connectionCompleter!.isCompleted) {
        _connectionCompleter!.complete(true);
        print('🎉 Connection and handshake completed successfully!');
      }
    });
  }
  
  /// Setup live data listener
  void _setupLiveDataListener() {
    if (_socket == null) return;
    
    _socket!.on('liveData', (data) {
      developer.log('Received liveData: $data', name: 'SocketManager');
      
      if (data != null && data is Map<String, dynamic>) {
        _liveDataController.add(data);
        
        // Handle different live data types
        switch (data['liveType']) {
          case 'routing':
            if (data['tripId'] != null) {
              developer.log('Routing data for trip: ${data['tripId']}', name: 'SocketManager');
              _routingController.add(data);
            }
            break;
          case 'trackerBroadcast':
            if (data['trackId'] != null) {
              developer.log('Tracker broadcast for track: ${data['trackId']}', name: 'SocketManager');
            }
            break;
        }
      }
    });
  }
  
  /// Clean up channel listeners on disconnect  
  void _cleanupChannelListeners() {
    if (_socket == null) return;
    
    _socket!.off('1');
    if (_mainChannel != null) {
      _socket!.off(_mainChannel!);
    }
    _socket!.off('liveData');
    
    // Trip route listeners are handled directly via socket events, no cleanup needed
  }
  
  /// Store a persistent listener that survives reconnections
  void _storePersistentListener(String event, Function(dynamic) callback) {
    _persistentListeners[event] = callback;
    _socket?.on(event, callback);
  }
  
  /// Restore all persistent listeners after reconnection
  void _restoreAllListeners() {
    if (_socket == null) return;
    
    print('🔄 Restoring ${_persistentListeners.length} persistent listeners');
    
    // Restore all persistent socket listeners
    _persistentListeners.forEach((event, callback) {
      _socket!.on(event, callback);
      developer.log('Restored listener for event: $event', name: 'SocketManager');
    });
    
    // Restore trip route listeners
    _tripRouteCallbacks.forEach((tripId, callback) {
      _restoreTripRouteListener(tripId, callback);
      developer.log('Restored trip route listener for: $tripId', name: 'SocketManager');
    });
    
    print('✅ All listeners restored');
  }
  
  /// Restore individual trip route listener
  void _restoreTripRouteListener(String tripId, Function(Routing) callback) {
    if (_socket == null) return;
    
    final routeEvent = '$tripId/routing';

    // Remove any existing listener for this event
    _socket?.off(routeEvent);
    
    // Set up the direct socket listener only (no duplicate stream subscription)
    _socket!.on(routeEvent, (data) {
      if (data != null && data is Map<String, dynamic>) {
        try {
          print('------ trip routing data received for $tripId');
          final routingResponse = Routing.fromJson(data);
          callback(routingResponse);
        } catch (e) {
          developer.log('Error parsing routing data: $e', name: 'SocketManager');
        }
      }
    });
    
    print('✅ Trip route listener restored for: $tripId');
  }
  
  /// Save location data to Biekwan service
  void biekwanSaveLocation(Map<String, dynamic> data) {
    if (_socket == null || _mainChannel == null) {
      print('Socket not connected or main channel not available');
      return;
    }
    
    print('Saving location to core: $_mainChannel');
    
    // Prepare data for transmission
    final locationData = Map<String, dynamic>.from(data);
    //locationData['deviceId'] = locationData['userid'];
    //locationData.remove('userid');
    
    // Emit location data
    _socket!.emit('$_mainChannel/core/save-track', locationData);
  }
  
  /// Emit custom event
  void emit(String event, dynamic data) {
    if (_socket?.connected == true) {
      _socket!.emit(event, data);
    } else {
      print('Cannot emit event - socket not connected');
    }
  }
  
  /// Listen to custom events (persists through reconnections)
  void on(String event, Function(dynamic) callback) {
    _storePersistentListener(event, callback);
  }
  
  /// Remove listener for event
  void off(String event) {
    _socket?.off(event);
    _persistentListeners.remove(event);
  }
  
  /// Create a new trip with optional pickup and required destination
  /// - If pickup is provided: type = "pickup-destination", codec can be pickup or destination
  /// - If pickup is null: type = "destination-only", codec must be destination
  Future<Map<String, dynamic>?> createTrip({
    required String tripId,
    TripLocation? pickup,
    required TripLocation destination,
    List<TripLocation>? waypoints,
    TripCodec? codec,
    List<String>? trackers,
  }) async {

    print('----- inside create trip');
    if (_biekwanServerUrl == null || _token == null) {
      print('Biekwan server URL or token not configured');
      developer.log('Biekwan server URL or token not configured', name: 'SocketManager');
      return null;
    }
    
    // Determine type and codec based on pickup presence
    final String tripType;
    final TripCodec finalCodec;
    
    if (pickup != null) {
      tripType = "pickup-destination";
      finalCodec = codec ?? TripCodec.pickup; // Default to pickup if not specified
    } else {
      tripType = "destination-only";
      finalCodec = TripCodec.destination; // Must be destination when no pickup
      if (codec == TripCodec.pickup) {
        developer.log('Warning: Cannot use pickup codec without pickup location. Using destination codec.', name: 'SocketManager');
      }
    }
    
    final data = <String, dynamic>{
      "type": tripType,
      "destination": destination.toJson(),
      "codec": finalCodec.value,
      "tripId": tripId,
    };
    
    // Only add pickup if provided
    if (pickup != null) {
      data["pickup"] = pickup.toJson();
    }
    
    if (waypoints != null && waypoints.isNotEmpty) {
      data['waypoints'] = waypoints.map((w) => w.toJson()).toList();
    }
    
    if (trackers != null && trackers.isNotEmpty) {
      data['trackers'] = trackers;
    }


    print('------data $data');
    
    try {
      final response = await http.post(
        Uri.parse('$_biekwanServerUrl/gaspei/trip/track/public'),
        headers: {
          'Content-Type': 'application/json',
          'x-live-key': _token!,
        },
        body: jsonEncode(data),
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body) as Map<String, dynamic>;
        print('------ response $responseData');
        developer.log('Trip created successfully: $responseData', name: 'SocketManager');
        return responseData;
      } else {
        print('------ response ${response.statusCode}, body: ${response.body}');
        developer.log('Failed to create trip: ${response.statusCode} - ${response.body}', name: 'SocketManager');
        return null;
      }
    } catch (e) {
      developer.log('Error creating trip: $e', name: 'SocketManager');
      return null;
    }
  }
  
  /// Listen to routing events for a specific trip with typed response
  void listenToTripRoute({
    required String tripId,
    required Function(Routing) onRouteData,
  }) {
    if (_socket == null) {
      print('Socket not connected - cannot listen to trip route');
      return;
    }
    
    // Stop existing listener for this trip if any
    stopListeningToTripRoute(tripId);
    
    // Store callback for reconnection persistence
    _tripRouteCallbacks[tripId] = onRouteData;
    
    print('Starting to listen for trip route: $tripId');
    
    // Use the restore method to set up the listener initially
    _restoreTripRouteListener(tripId, onRouteData);
    
    print('✅ Now listening to trip route: $tripId');
  }
  
  /// Stop listening to routing events for a specific trip
  void stopListeningToTripRoute(String tripId) {
    final routeEvent = '$tripId/routing';
    
    print('Stopping listener for trip route: $routeEvent');
    
    // Remove socket listener
    _socket?.off(routeEvent);
    
    // Remove from persistent storage
    _tripRouteCallbacks.remove(tripId);
    
    print('✅ Stopped listening to trip route: $tripId');
  }
  
  /// Stop all active trip route listeners
  void stopAllTripRouteListeners() {
    print('Stopping all trip route listeners');
    
    for (final tripId in _tripRouteCallbacks.keys.toList()) {
      stopListeningToTripRoute(tripId);
    }
  }
  
  /// Get list of active trip listeners
  List<String> get activeTripListeners => _tripRouteCallbacks.keys.toList();
  
  /// Update trip codec (pickup/destination)
  Future<Map<String, dynamic>?> updateTripCodec({
    required String tripId,
    required TripCodec codec,
    Map<String, dynamic>? additionalData,
  }) async {
    if (_biekwanServerUrl == null || _token == null) {
      developer.log('Biekwan server URL or token not configured', name: 'SocketManager');
      return null;
    }
    
    final data = <String, dynamic>{
      "tripId": tripId,
      "codec": codec.value,
    };
    
    if (additionalData != null) {
      data.addAll(additionalData);
    }
    
    try {
      final response = await http.put(
        Uri.parse('$_biekwanServerUrl/gaspei/trip/track/public'),
        headers: {
          'Content-Type': 'application/json',
          'x-live-key': _token!,
        },
        body: jsonEncode(data),
      );
      
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body) as Map<String, dynamic>;
        developer.log('Trip codec updated successfully: $responseData', name: 'SocketManager');
        return responseData;
      } else {
        developer.log('Failed to update trip codec: ${response.statusCode} - ${response.body}', name: 'SocketManager');
        return null;
      }
    } catch (e) {
      developer.log('Error updating trip codec: $e', name: 'SocketManager');
      return null;
    }
  }
  
  /// Disconnect from socket
  Future<void> disconnect() async {
    if (_socket != null) {
      _cleanupChannelListeners();
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
      _mainChannel = null;
    }
  }
  
  /// Dispose resources
  void dispose() {
    stopAllTripRouteListeners();
    disconnect();
    _liveDataController.close();
    _routingController.close();
    _persistentListeners.clear();
    _tripRouteCallbacks.clear();
  }
}

/// Simple synchronization helper
void synchronized(Object lock, void Function() action) {
  action();
}
