import 'dart:async';
import 'package:biekwan_turn_by_turn_navigation/biekwan_turn_by_turn_navigation.dart';

void main() async {
  print('🚀 Testing Persistent Listeners...');
  
  final socketManager = SocketConnectionManager.instance;
  
  // Initialize connection
  await socketManager.initializeConnection(
    token: '675964a0c78b4e982dc09bad',
    biekwanServerUrl: 'https://app.gaspei.com',
    initialChannel: '1',
  );
  
  // Add a persistent custom listener
  socketManager.on('custom_event', (data) {
    print('📢 Custom Event Received: $data');
  });
  
  // Add trip route listener
  socketManager.listenToTripRoute(
    tripId: 'test_trip_123',
    onRouteData: (routingResponse) {
      print('🗺️ Route Update for test_trip_123:');
      print('   Speed: ${routingResponse.speed} km/h');
      print('   Total Distance: ${routingResponse.totalDistance}m');
      print('   Remaining: ${routingResponse.moreDetails?.distanceOfRemainingPoli}m');
    },
  );
  
  print('✅ Listeners registered');
  print('🔄 Monitoring for 60 seconds...');
  print('💡 Try disconnecting internet to test listener restoration');
  
  // Monitor connection and listener status
  Timer.periodic(Duration(seconds: 10), (timer) {
    final status = socketManager.isConnected ? "🟢 Connected" : "🔴 Disconnected";
    print('📊 Status: $status | Channel: ${socketManager.mainChannel ?? "None"}');
    
    // Stop after 60 seconds
    if (timer.tick >= 6) {
      timer.cancel();
      print('⏹️ Test completed');
      
      // Cleanup
      socketManager.stopListeningToTripRoute('test_trip_123');
      socketManager.off('custom_event');
      
      print('🧹 Listeners cleaned up');
    }
  });
  
  // Keep alive
  await Future.delayed(Duration(seconds: 65));
}
