part of 'generated.dart';

class CreateCropVariablesBuilder {
  String name;
  String type;
  Optional<String> _description = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _idealGrowingConditions = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _commonDiseases = Optional.optional(nativeFromJson, nativeToJson);

  final FirebaseDataConnect _dataConnect;  CreateCropVariablesBuilder description(String? t) {
   _description.value = t;
   return this;
  }
  CreateCropVariablesBuilder idealGrowingConditions(String? t) {
   _idealGrowingConditions.value = t;
   return this;
  }
  CreateCropVariablesBuilder commonDiseases(String? t) {
   _commonDiseases.value = t;
   return this;
  }

  CreateCropVariablesBuilder(this._dataConnect, {required  this.name,required  this.type,});
  Deserializer<CreateCropData> dataDeserializer = (dynamic json)  => CreateCropData.fromJson(jsonDecode(json));
  Serializer<CreateCropVariables> varsSerializer = (CreateCropVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<CreateCropData, CreateCropVariables>> execute() {
    return ref().execute();
  }

  MutationRef<CreateCropData, CreateCropVariables> ref() {
    CreateCropVariables vars= CreateCropVariables(name: name,type: type,description: _description,idealGrowingConditions: _idealGrowingConditions,commonDiseases: _commonDiseases,);
    return _dataConnect.mutation("CreateCrop", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class CreateCropCropInsert {
  final String id;
  CreateCropCropInsert.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final CreateCropCropInsert otherTyped = other as CreateCropCropInsert;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  CreateCropCropInsert({
    required this.id,
  });
}

@immutable
class CreateCropData {
  final CreateCropCropInsert crop_insert;
  CreateCropData.fromJson(dynamic json):
  
  crop_insert = CreateCropCropInsert.fromJson(json['crop_insert']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final CreateCropData otherTyped = other as CreateCropData;
    return crop_insert == otherTyped.crop_insert;
    
  }
  @override
  int get hashCode => crop_insert.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['crop_insert'] = crop_insert.toJson();
    return json;
  }

  CreateCropData({
    required this.crop_insert,
  });
}

@immutable
class CreateCropVariables {
  final String name;
  final String type;
  late final Optional<String>description;
  late final Optional<String>idealGrowingConditions;
  late final Optional<String>commonDiseases;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  CreateCropVariables.fromJson(Map<String, dynamic> json):
  
  name = nativeFromJson<String>(json['name']),
  type = nativeFromJson<String>(json['type']) {
  
  
  
  
    description = Optional.optional(nativeFromJson, nativeToJson);
    description.value = json['description'] == null ? null : nativeFromJson<String>(json['description']);
  
  
    idealGrowingConditions = Optional.optional(nativeFromJson, nativeToJson);
    idealGrowingConditions.value = json['idealGrowingConditions'] == null ? null : nativeFromJson<String>(json['idealGrowingConditions']);
  
  
    commonDiseases = Optional.optional(nativeFromJson, nativeToJson);
    commonDiseases.value = json['commonDiseases'] == null ? null : nativeFromJson<String>(json['commonDiseases']);
  
  }
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final CreateCropVariables otherTyped = other as CreateCropVariables;
    return name == otherTyped.name && 
    type == otherTyped.type && 
    description == otherTyped.description && 
    idealGrowingConditions == otherTyped.idealGrowingConditions && 
    commonDiseases == otherTyped.commonDiseases;
    
  }
  @override
  int get hashCode => Object.hashAll([name.hashCode, type.hashCode, description.hashCode, idealGrowingConditions.hashCode, commonDiseases.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['name'] = nativeToJson<String>(name);
    json['type'] = nativeToJson<String>(type);
    if(description.state == OptionalState.set) {
      json['description'] = description.toJson();
    }
    if(idealGrowingConditions.state == OptionalState.set) {
      json['idealGrowingConditions'] = idealGrowingConditions.toJson();
    }
    if(commonDiseases.state == OptionalState.set) {
      json['commonDiseases'] = commonDiseases.toJson();
    }
    return json;
  }

  CreateCropVariables({
    required this.name,
    required this.type,
    required this.description,
    required this.idealGrowingConditions,
    required this.commonDiseases,
  });
}

