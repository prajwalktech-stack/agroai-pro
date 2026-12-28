part of 'generated.dart';

class SaveDiseaseDetectionVariablesBuilder {
  String imageUrl;
  String detectedDisease;
  double confidenceScore;
  DateTime detectionDate;
  String cropId;
  Optional<String> _recommendedTreatment = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _notes = Optional.optional(nativeFromJson, nativeToJson);

  final FirebaseDataConnect _dataConnect;  SaveDiseaseDetectionVariablesBuilder recommendedTreatment(String? t) {
   _recommendedTreatment.value = t;
   return this;
  }
  SaveDiseaseDetectionVariablesBuilder notes(String? t) {
   _notes.value = t;
   return this;
  }

  SaveDiseaseDetectionVariablesBuilder(this._dataConnect, {required  this.imageUrl,required  this.detectedDisease,required  this.confidenceScore,required  this.detectionDate,required  this.cropId,});
  Deserializer<SaveDiseaseDetectionData> dataDeserializer = (dynamic json)  => SaveDiseaseDetectionData.fromJson(jsonDecode(json));
  Serializer<SaveDiseaseDetectionVariables> varsSerializer = (SaveDiseaseDetectionVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<SaveDiseaseDetectionData, SaveDiseaseDetectionVariables>> execute() {
    return ref().execute();
  }

  MutationRef<SaveDiseaseDetectionData, SaveDiseaseDetectionVariables> ref() {
    SaveDiseaseDetectionVariables vars= SaveDiseaseDetectionVariables(imageUrl: imageUrl,detectedDisease: detectedDisease,confidenceScore: confidenceScore,detectionDate: detectionDate,cropId: cropId,recommendedTreatment: _recommendedTreatment,notes: _notes,);
    return _dataConnect.mutation("SaveDiseaseDetection", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class SaveDiseaseDetectionDiseaseDetectionInsert {
  final String id;
  SaveDiseaseDetectionDiseaseDetectionInsert.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final SaveDiseaseDetectionDiseaseDetectionInsert otherTyped = other as SaveDiseaseDetectionDiseaseDetectionInsert;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  SaveDiseaseDetectionDiseaseDetectionInsert({
    required this.id,
  });
}

@immutable
class SaveDiseaseDetectionData {
  final SaveDiseaseDetectionDiseaseDetectionInsert diseaseDetection_insert;
  SaveDiseaseDetectionData.fromJson(dynamic json):
  
  diseaseDetection_insert = SaveDiseaseDetectionDiseaseDetectionInsert.fromJson(json['diseaseDetection_insert']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final SaveDiseaseDetectionData otherTyped = other as SaveDiseaseDetectionData;
    return diseaseDetection_insert == otherTyped.diseaseDetection_insert;
    
  }
  @override
  int get hashCode => diseaseDetection_insert.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['diseaseDetection_insert'] = diseaseDetection_insert.toJson();
    return json;
  }

  SaveDiseaseDetectionData({
    required this.diseaseDetection_insert,
  });
}

@immutable
class SaveDiseaseDetectionVariables {
  final String imageUrl;
  final String detectedDisease;
  final double confidenceScore;
  final DateTime detectionDate;
  final String cropId;
  late final Optional<String>recommendedTreatment;
  late final Optional<String>notes;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  SaveDiseaseDetectionVariables.fromJson(Map<String, dynamic> json):
  
  imageUrl = nativeFromJson<String>(json['imageUrl']),
  detectedDisease = nativeFromJson<String>(json['detectedDisease']),
  confidenceScore = nativeFromJson<double>(json['confidenceScore']),
  detectionDate = nativeFromJson<DateTime>(json['detectionDate']),
  cropId = nativeFromJson<String>(json['cropId']) {
  
  
  
  
  
  
  
    recommendedTreatment = Optional.optional(nativeFromJson, nativeToJson);
    recommendedTreatment.value = json['recommendedTreatment'] == null ? null : nativeFromJson<String>(json['recommendedTreatment']);
  
  
    notes = Optional.optional(nativeFromJson, nativeToJson);
    notes.value = json['notes'] == null ? null : nativeFromJson<String>(json['notes']);
  
  }
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final SaveDiseaseDetectionVariables otherTyped = other as SaveDiseaseDetectionVariables;
    return imageUrl == otherTyped.imageUrl && 
    detectedDisease == otherTyped.detectedDisease && 
    confidenceScore == otherTyped.confidenceScore && 
    detectionDate == otherTyped.detectionDate && 
    cropId == otherTyped.cropId && 
    recommendedTreatment == otherTyped.recommendedTreatment && 
    notes == otherTyped.notes;
    
  }
  @override
  int get hashCode => Object.hashAll([imageUrl.hashCode, detectedDisease.hashCode, confidenceScore.hashCode, detectionDate.hashCode, cropId.hashCode, recommendedTreatment.hashCode, notes.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['imageUrl'] = nativeToJson<String>(imageUrl);
    json['detectedDisease'] = nativeToJson<String>(detectedDisease);
    json['confidenceScore'] = nativeToJson<double>(confidenceScore);
    json['detectionDate'] = nativeToJson<DateTime>(detectionDate);
    json['cropId'] = nativeToJson<String>(cropId);
    if(recommendedTreatment.state == OptionalState.set) {
      json['recommendedTreatment'] = recommendedTreatment.toJson();
    }
    if(notes.state == OptionalState.set) {
      json['notes'] = notes.toJson();
    }
    return json;
  }

  SaveDiseaseDetectionVariables({
    required this.imageUrl,
    required this.detectedDisease,
    required this.confidenceScore,
    required this.detectionDate,
    required this.cropId,
    required this.recommendedTreatment,
    required this.notes,
  });
}

