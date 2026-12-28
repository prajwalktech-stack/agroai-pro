part of 'generated.dart';

class ListCropsVariablesBuilder {
  Optional<int> _limit = Optional.optional(nativeFromJson, nativeToJson);

  final FirebaseDataConnect _dataConnect;
  ListCropsVariablesBuilder limit(int? t) {
   _limit.value = t;
   return this;
  }

  ListCropsVariablesBuilder(this._dataConnect, );
  Deserializer<ListCropsData> dataDeserializer = (dynamic json)  => ListCropsData.fromJson(jsonDecode(json));
  Serializer<ListCropsVariables> varsSerializer = (ListCropsVariables vars) => jsonEncode(vars.toJson());
  Future<QueryResult<ListCropsData, ListCropsVariables>> execute() {
    return ref().execute();
  }

  QueryRef<ListCropsData, ListCropsVariables> ref() {
    ListCropsVariables vars= ListCropsVariables(limit: _limit,);
    return _dataConnect.query("ListCrops", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class ListCropsCrops {
  final String id;
  final String name;
  final String type;
  final String? description;
  final String? idealGrowingConditions;
  final String? commonDiseases;
  final Timestamp createdAt;
  ListCropsCrops.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']),
  name = nativeFromJson<String>(json['name']),
  type = nativeFromJson<String>(json['type']),
  description = json['description'] == null ? null : nativeFromJson<String>(json['description']),
  idealGrowingConditions = json['idealGrowingConditions'] == null ? null : nativeFromJson<String>(json['idealGrowingConditions']),
  commonDiseases = json['commonDiseases'] == null ? null : nativeFromJson<String>(json['commonDiseases']),
  createdAt = Timestamp.fromJson(json['createdAt']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListCropsCrops otherTyped = other as ListCropsCrops;
    return id == otherTyped.id && 
    name == otherTyped.name && 
    type == otherTyped.type && 
    description == otherTyped.description && 
    idealGrowingConditions == otherTyped.idealGrowingConditions && 
    commonDiseases == otherTyped.commonDiseases && 
    createdAt == otherTyped.createdAt;
    
  }
  @override
  int get hashCode => Object.hashAll([id.hashCode, name.hashCode, type.hashCode, description.hashCode, idealGrowingConditions.hashCode, commonDiseases.hashCode, createdAt.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    json['name'] = nativeToJson<String>(name);
    json['type'] = nativeToJson<String>(type);
    if (description != null) {
      json['description'] = nativeToJson<String?>(description);
    }
    if (idealGrowingConditions != null) {
      json['idealGrowingConditions'] = nativeToJson<String?>(idealGrowingConditions);
    }
    if (commonDiseases != null) {
      json['commonDiseases'] = nativeToJson<String?>(commonDiseases);
    }
    json['createdAt'] = createdAt.toJson();
    return json;
  }

  ListCropsCrops({
    required this.id,
    required this.name,
    required this.type,
    this.description,
    this.idealGrowingConditions,
    this.commonDiseases,
    required this.createdAt,
  });
}

@immutable
class ListCropsData {
  final List<ListCropsCrops> crops;
  ListCropsData.fromJson(dynamic json):
  
  crops = (json['crops'] as List<dynamic>)
        .map((e) => ListCropsCrops.fromJson(e))
        .toList();
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListCropsData otherTyped = other as ListCropsData;
    return crops == otherTyped.crops;
    
  }
  @override
  int get hashCode => crops.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['crops'] = crops.map((e) => e.toJson()).toList();
    return json;
  }

  ListCropsData({
    required this.crops,
  });
}

@immutable
class ListCropsVariables {
  late final Optional<int>limit;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  ListCropsVariables.fromJson(Map<String, dynamic> json) {
  
  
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

    final ListCropsVariables otherTyped = other as ListCropsVariables;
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

  ListCropsVariables({
    required this.limit,
  });
}

