

class RouteLatLng {
  /// Creates a geographical location specified in degrees [latitude] and
  /// [longitude].
  ///
  /// The latitude is clamped to the inclusive interval from -90.0 to +90.0.
  ///
  /// The longitude is normalized to the half-open interval from -180.0
  /// (inclusive) to +180.0 (exclusive).
  const RouteLatLng(double latitude, double longitude)
      : latitude =
  latitude < -90.0 ? -90.0 : (90.0 < latitude ? 90.0 : latitude),
  // Avoids normalization if possible to prevent unnecessary loss of precision
        longitude = longitude >= -180 && longitude < 180
            ? longitude
            : (longitude + 180.0) % 360.0 - 180.0;

  /// The latitude in degrees between -90.0 and 90.0, both inclusive.
  final double latitude;

  /// The longitude in degrees between -180.0 (inclusive) and 180.0 (exclusive).
  final double longitude;

  /// Converts this object to something serializable in JSON.
  Object toJson() {
    return <double>[latitude, longitude];
  }

  /// Initialize a LatLng from an \[lat, lng\] array.
  static RouteLatLng? fromJson(Object? json) {
    if (json == null) {
      return null;
    }
    assert(json is List && json.length == 2);
    final List<Object?> list = json as List<Object?>;
    return RouteLatLng(list[0]! as double, list[1]! as double);
  }

  @override
  bool operator ==(Object other) {
    return other is RouteLatLng &&
        other.latitude == latitude &&
        other.longitude == longitude;
  }

  @override
  int get hashCode => Object.hash(latitude, longitude);
}

/// Enum for trip codec status
enum TripCodec {
  pickup('pickup'),
  destination('destination');
  
  const TripCodec(this.value);
  final String value;
}

/// Trip location data model
class TripLocation {
  final String city;
  final String region;
  final String place;
  final double latitude;
  final double longitude;

  const TripLocation({
    required this.city,
    required this.region,
    required this.place,
    required this.latitude,
    required this.longitude,
  });

  Map<String, dynamic> toJson() => {
    'city': city,
    'region': region,
    'place': place,
    'latitude': latitude,
    'longitude': longitude,
  };

  factory TripLocation.fromJson(Map<String, dynamic> json) => TripLocation(
    city: json['city'] ?? 'N/A',
    region: json['region'] ?? 'N/A',
    place: json['place'] ?? 'Unknown',
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
  );
}

class Routing {
  String? logger;
  double? speed;
  MoreDetails? moreDetails;
  double? totalDistance;
  double? totalTime;
  List<RouteLatLng>? reducedPolyline;
  Closest? closest;
  bool? range;
  List<Tracker>? trackers;

  Routing({
    this.logger,
    this.speed,
    this.moreDetails,
    this.totalDistance,
    this.totalTime,
    this.reducedPolyline,
    this.closest,
    this.range,
    this.trackers,
  });

  factory Routing.fromJson(json)
  {

    List<dynamic> values = json['reducedPolyline']??[];
    List<RouteLatLng> reducedPolyList =
    values
        .where((e) => e != null && e['lat'] != null && e['lng'] != null)
        .map((e) => RouteLatLng(
      (e['lat'] as num).toDouble(),
      (e['lng'] as num).toDouble(),
    ))
        .toList();

    return Routing(
      logger: json['logger'],
      speed: (json['speed'] as num?)?.toDouble(),
      moreDetails: json['moreDetails'] != null
          ? MoreDetails.fromJson(json['moreDetails'])
          : null,
      totalDistance: (json['totalDistance'] as num?)?.toDouble(),
      totalTime: (json['totalTime'] as num?)?.toDouble(),
      reducedPolyline: reducedPolyList,
      closest: json['closest'] != null
          ? Closest.fromJson(json['closest'])
          : null,
      range: json['range'] as bool?,
      trackers: (json['trackers'] as List?)
          ?.map((e) => Tracker.fromJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'logger': logger,
    'speed': speed,
    'moreDetails': moreDetails?.toJson(),
    'totalDistance': totalDistance,
    'totalTime': totalTime,
    'reducedPolyline': reducedPolyline,
    'closest': closest?.toJson(),
    'range': range,
    'trackers': trackers?.map((e) => e.toJson()).toList(),
  };
}

class MoreDetails {
  double? distanceOfRemainingPoli;
  int? timeOfRemainingPoli;
  double? totalRoutesDistance;
  bool? movingTo;

  MoreDetails({
    this.distanceOfRemainingPoli,
    this.timeOfRemainingPoli,
    this.totalRoutesDistance,
    this.movingTo,
  });

  factory MoreDetails.fromJson(json) => MoreDetails(
    distanceOfRemainingPoli:
    (json['distanceOfRemainingPoli'] as num?)?.toDouble(),
    timeOfRemainingPoli: json['timeOfRemainingPoli'] as int?,
    totalRoutesDistance:
    (json['totalRoutesDistance'] as num?)?.toDouble(),
    movingTo: json['movingTo'] as bool?,
  );

  Map<String, dynamic> toJson() => {
    'distanceOfRemainingPoli': distanceOfRemainingPoli,
    'timeOfRemainingPoli': timeOfRemainingPoli,
    'totalRoutesDistance': totalRoutesDistance,
    'movingTo': movingTo,
  };
}

class Closest {
  double? distance;
  double? lat;
  double? lng;
  int? key;
  int? arrPosition;

  Closest({
    this.distance,
    this.lat,
    this.lng,
    this.key,
    this.arrPosition,
  });

  factory Closest.fromJson(json) => Closest(
    distance: (json['distance'] as num?)?.toDouble(),
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
    key: json['key'] as int?,
    arrPosition: json['arrPosition'] as int?,
  );

  Map<String, dynamic> toJson() => {
    'distance': distance,
    'lat': lat,
    'lng': lng,
    'key': key,
    'arrPosition': arrPosition,
  };
}

class Tracker {
  String? trackId;
  String? tripId;
  Loc? loc;
  double? distance;
  double? time;
  String? message;
  List<List<double>>? filteredCord;
  List<Route>? routes;

  Tracker({
    this.trackId,
    this.tripId,
    this.loc,
    this.distance,
    this.time,
    this.message,
    this.filteredCord,
    this.routes,
  });

  factory Tracker.fromJson(json) => Tracker(
    trackId: json['trackId'],
    tripId: json['tripId'],
    loc: json['loc'] != null ? Loc.fromJson(json['loc']) : null,
    distance: (json['distance'] as num?)?.toDouble(),
    time: (json['time'] as num?)?.toDouble(),
    message: json['message'],
    filteredCord: (json['filteredCord'] as List?)
        ?.map((e) => (e as List).map((i) => i as double).toList())
        .toList(),
    routes: (json['routes'] as List?)
        ?.map((e) => Route.fromJson(e))
        .toList(),
  );

  Map<String, dynamic> toJson() => {
    'trackId': trackId,
    'tripId': tripId,
    'loc': loc?.toJson(),
    'distance': distance,
    'time': time,
    'message': message,
    'filteredCord': filteredCord,
    'routes': routes?.map((e) => e.toJson()).toList(),
  };
}

class Loc {
  String? trackId;
  double? lat;
  double? lng;
  String? codec;

  Loc({this.trackId, this.lat, this.lng, this.codec});

  factory Loc.fromJson(json) => Loc(
    trackId: json['trackId'],
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
    codec: json['codec'],
  );

  Map<String, dynamic> toJson() => {
    'trackId': trackId,
    'lat': lat,
    'lng': lng,
    'codec': codec,
  };
}

class Route {
  Distance? distance;
  DurationR? duration;
  Location? endLocation;
  String? htmlInstructions;
  String? maneuver;
  Polyline? polyline;
  Location? startLocation;
  String? travelMode;
  int? key;
  int? id;
  List<List<double>>? hiddenCoordinates;

  Route({
    this.distance,
    this.duration,
    this.endLocation,
    this.htmlInstructions,
    this.maneuver,
    this.polyline,
    this.startLocation,
    this.travelMode,
    this.key,
    this.id,
    this.hiddenCoordinates,
  });

  factory Route.fromJson(json) => Route(
    distance: json['distance'] != null
        ? Distance.fromJson(json['distance'])
        : null,
    duration: json['duration'] != null
        ? DurationR.fromJson(json['duration'])
        : null,
    endLocation: json['end_location'] != null
        ? Location.fromJson(json['end_location'])
        : null,
    htmlInstructions: json['html_instructions'],
    maneuver: json['maneuver'],
    polyline: json['polyline'] != null
        ? Polyline.fromJson(json['polyline'])
        : null,
    startLocation: json['start_location'] != null
        ? Location.fromJson(json['start_location'])
        : null,
    travelMode: json['travel_mode'],
    key: json['key'] as int?,
    id: json['id'] as int?,
    hiddenCoordinates: (json['hidden_coordinates'] as List?)
        ?.map((e) => (e as List).map((i) => i as double).toList())
        .toList(),
  );

  Map<String, dynamic> toJson() => {
    'distance': distance?.toJson(),
    'duration': duration?.toJson(),
    'end_location': endLocation?.toJson(),
    'html_instructions': htmlInstructions,
    'maneuver': maneuver,
    'polyline': polyline?.toJson(),
    'start_location': startLocation?.toJson(),
    'travel_mode': travelMode,
    'key': key,
    'id': id,
    'hidden_coordinates': hiddenCoordinates,
  };
}

class Distance {
  String? text;
  int? value;

  Distance({this.text, this.value});

  factory Distance.fromJson(json) => Distance(
    text: json['text'],
    value: json['value'] as int?,
  );

  Map<String, dynamic> toJson() => {
    'text': text,
    'value': value,
  };
}

class DurationR {
  String? text;
  int? value;

  DurationR({this.text, this.value});

  factory DurationR.fromJson(json) => DurationR(
    text: json['text'],
    value: json['value'] as int?,
  );

  Map<String, dynamic> toJson() => {
    'text': text,
    'value': value,
  };
}

class Location {
  double? lat;
  double? lng;

  Location({this.lat, this.lng});

  factory Location.fromJson(json) => Location(
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'lat': lat,
    'lng': lng,
  };
}

class Polyline {
  String? points;

  Polyline({this.points});

  factory Polyline.fromJson(json) => Polyline(
    points: json['points'],
  );

  Map<String, dynamic> toJson() => {
    'points': points,
  };
}