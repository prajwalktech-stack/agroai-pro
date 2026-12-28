part of 'generated.dart';

class ListMyDiseaseDetectionsVariablesBuilder {
  Optional<int> _limit = Optional.optional(nativeFromJson, nativeToJson);

  final FirebaseDataConnect _dataConnect;
  ListMyDiseaseDetectionsVariablesBuilder limit(int? t) {
   _limit.value = t;
   return this;
  }

  ListMyDiseaseDetectionsVariablesBuilder(this._dataConnect, );
  Deserializer<ListMyDiseaseDetectionsData> dataDeserializer = (dynamic json)  => ListMyDiseaseDetectionsData.fromJson(jsonDecode(json));
  Serializer<ListMyDiseaseDetectionsVariables> varsSerializer = (ListMyDiseaseDetectionsVariables vars) => jsonEncode(vars.toJson());
  Future<QueryResult<ListMyDiseaseDetectionsData, ListMyDiseaseDetectionsVariables>> execute() {
    return ref().execute();
  }

  QueryRef<ListMyDiseaseDetectionsData, ListMyDiseaseDetectionsVariables> ref() {
    ListMyDiseaseDetectionsVariables vars= ListMyDiseaseDetectionsVariables(limit: _limit,);
    return _dataConnect.query("ListMyDiseaseDetections", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class ListMyDiseaseDetectionsDiseaseDetections {
  final String id;
  final String imageUrl;
  final String detectedDisease;
  final double confidenceScore;
  final DateTime detectionDate;
  final String? recommendedTreatment;
  final ListMyDiseaseDetectionsDiseaseDetectionsCrop crop;
  final String? notes;
  final Timestamp createdAt;
  ListMyDiseaseDetectionsDiseaseDetections.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']),
  imageUrl = nativeFromJson<String>(json['imageUrl']),
  detectedDisease = nativeFromJson<String>(json['detectedDisease']),
  confidenceScore = nativeFromJson<double>(json['confidenceScore']),
  detectionDate = nativeFromJson<DateTime>(json['detectionDate']),
  recommendedTreatment = json['recommendedTreatment'] == null ? null : nativeFromJson<String>(json['recommendedTreatment']),
  crop = ListMyDiseaseDetectionsDiseaseDetectionsCrop.fromJson(json['crop']),
  notes = json['notes'] == null ? null : nativeFromJson<String>(json['notes']),
  createdAt = Timestamp.fromJson(json['createdAt']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMyDiseaseDetectionsDiseaseDetections otherTyped = other as ListMyDiseaseDetectionsDiseaseDetections;
    return id == otherTyped.id && 
    imageUrl == otherTyped.imageUrl && 
    detectedDisease == otherTyped.detectedDisease && 
    confidenceScore == otherTyped.confidenceScore && 
    detectionDate == otherTyped.detectionDate && 
    recommendedTreatment == otherTyped.recommendedTreatment && 
    crop == otherTyped.crop && 
    notes == otherTyped.notes && 
    createdAt == otherTyped.createdAt;
    
  }
  @override
  int get hashCode => Object.hashAll([id.hashCode, imageUrl.hashCode, detectedDisease.hashCode, confidenceScore.hashCode, detectionDate.hashCode, recommendedTreatment.hashCode, crop.hashCode, notes.hashCode, createdAt.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    json['imageUrl'] = nativeToJson<String>(imageUrl);
    json['detectedDisease'] = nativeToJson<String>(detectedDisease);
    json['confidenceScore'] = nativeToJson<double>(confidenceScore);
    json['detectionDate'] = nativeToJson<DateTime>(detectionDate);
    if (recommendedTreatment != null) {
      json['recommendedTreatment'] = nativeToJson<String?>(recommendedTreatment);
    }
    json['crop'] = crop.toJson();
    if (notes != null) {
      json['notes'] = nativeToJson<String?>(notes);
    }
    json['createdAt'] = createdAt.toJson();
    return json;
  }

  ListMyDiseaseDetectionsDiseaseDetections({
    required this.id,
    required this.imageUrl,
    required this.detectedDisease,
    required this.confidenceScore,
    required this.detectionDate,
    this.recommendedTreatment,
    required this.crop,
    this.notes,
    required this.createdAt,
  });
}

@immutable
class ListMyDiseaseDetectionsDiseaseDetectionsCrop {
  final String name;
  final String type;
  ListMyDiseaseDetectionsDiseaseDetectionsCrop.fromJson(dynamic json):
  
  name = nativeFromJson<String>(json['name']),
  type = nativeFromJson<String>(json['type']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMyDiseaseDetectionsDiseaseDetectionsCrop otherTyped = other as ListMyDiseaseDetectionsDiseaseDetectionsCrop;
    return name == otherTyped.name && 
    type == otherTyped.type;
    
  }
  @override
  int get hashCode => Object.hashAll([name.hashCode, type.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['name'] = nativeToJson<String>(name);
    json['type'] = nativeToJson<String>(type);
    return json;
  }

  ListMyDiseaseDetectionsDiseaseDetectionsCrop({
    required this.name,
    required this.type,
  });
}

@immutable
class ListMyDiseaseDetectionsData {
  final List<ListMyDiseaseDetectionsDiseaseDetections> diseaseDetections;
  ListMyDiseaseDetectionsData.fromJson(dynamic json):
  
  diseaseDetections = (json['diseaseDetections'] as List<dynamic>)
        .map((e) => ListMyDiseaseDetectionsDiseaseDetections.fromJson(e))
        .toList();
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMyDiseaseDetectionsData otherTyped = other as ListMyDiseaseDetectionsData;
    return diseaseDetections == otherTyped.diseaseDetections;
    
  }
  @override
  int get hashCode => diseaseDetections.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['diseaseDetections'] = diseaseDetections.map((e) => e.toJson()).toList();
    return json;
  }

  ListMyDiseaseDetectionsData({
    required this.diseaseDetections,
  });
}

@immutable
class ListMyDiseaseDetectionsVariables {
  late final Optional<int>limit;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  ListMyDiseaseDetectionsVariables.fromJson(Map<String, dynamic> json) {
  
  
    limit = Optional.optional(nativeFromJson, nativeToJson);
    limit.value = json['limit'] == null ? null : nativeFromJson<int>(json['limit']);
  
  }
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMyDiseaseDetectionsVariables otherTyped = other as ListMyDiseaseDetectionsVariables;
    return limit == otherTyped.limit;
    
  }
  @override
  int get hashCode => limit.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    if(limit.state == OptionalState.set) {
      json['limit'] = limit.toJson();
    }
    return json;
  }

  ListMyDiseaseDetectionsVariables({
    required this.limit,
  });
}

