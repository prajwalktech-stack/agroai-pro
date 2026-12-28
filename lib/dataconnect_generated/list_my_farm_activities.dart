part of 'generated.dart';

class ListMyFarmActivitiesVariablesBuilder {
  Optional<int> _limit = Optional.optional(nativeFromJson, nativeToJson);

  final FirebaseDataConnect _dataConnect;
  ListMyFarmActivitiesVariablesBuilder limit(int? t) {
   _limit.value = t;
   return this;
  }

  ListMyFarmActivitiesVariablesBuilder(this._dataConnect, );
  Deserializer<ListMyFarmActivitiesData> dataDeserializer = (dynamic json)  => ListMyFarmActivitiesData.fromJson(jsonDecode(json));
  Serializer<ListMyFarmActivitiesVariables> varsSerializer = (ListMyFarmActivitiesVariables vars) => jsonEncode(vars.toJson());
  Future<QueryResult<ListMyFarmActivitiesData, ListMyFarmActivitiesVariables>> execute() {
    return ref().execute();
  }

  QueryRef<ListMyFarmActivitiesData, ListMyFarmActivitiesVariables> ref() {
    ListMyFarmActivitiesVariables vars= ListMyFarmActivitiesVariables(limit: _limit,);
    return _dataConnect.query("ListMyFarmActivities", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class ListMyFarmActivitiesFarmActivities {
  final String id;
  final String activityType;
  final DateTime activityDate;
  final String? description;
  final String? notes;
  final double? quantity;
  final String? unit;
  final ListMyFarmActivitiesFarmActivitiesCrop? crop;
  final Timestamp createdAt;
  ListMyFarmActivitiesFarmActivities.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']),
  activityType = nativeFromJson<String>(json['activityType']),
  activityDate = nativeFromJson<DateTime>(json['activityDate']),
  description = json['description'] == null ? null : nativeFromJson<String>(json['description']),
  notes = json['notes'] == null ? null : nativeFromJson<String>(json['notes']),
  quantity = json['quantity'] == null ? null : nativeFromJson<double>(json['quantity']),
  unit = json['unit'] == null ? null : nativeFromJson<String>(json['unit']),
  crop = json['crop'] == null ? null : ListMyFarmActivitiesFarmActivitiesCrop.fromJson(json['crop']),
  createdAt = Timestamp.fromJson(json['createdAt']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMyFarmActivitiesFarmActivities otherTyped = other as ListMyFarmActivitiesFarmActivities;
    return id == otherTyped.id && 
    activityType == otherTyped.activityType && 
    activityDate == otherTyped.activityDate && 
    description == otherTyped.description && 
    notes == otherTyped.notes && 
    quantity == otherTyped.quantity && 
    unit == otherTyped.unit && 
    crop == otherTyped.crop && 
    createdAt == otherTyped.createdAt;
    
  }
  @override
  int get hashCode => Object.hashAll([id.hashCode, activityType.hashCode, activityDate.hashCode, description.hashCode, notes.hashCode, quantity.hashCode, unit.hashCode, crop.hashCode, createdAt.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    json['activityType'] = nativeToJson<String>(activityType);
    json['activityDate'] = nativeToJson<DateTime>(activityDate);
    if (description != null) {
      json['description'] = nativeToJson<String?>(description);
    }
    if (notes != null) {
      json['notes'] = nativeToJson<String?>(notes);
    }
    if (quantity != null) {
      json['quantity'] = nativeToJson<double?>(quantity);
    }
    if (unit != null) {
      json['unit'] = nativeToJson<String?>(unit);
    }
    if (crop != null) {
      json['crop'] = crop!.toJson();
    }
    json['createdAt'] = createdAt.toJson();
    return json;
  }

  ListMyFarmActivitiesFarmActivities({
    required this.id,
    required this.activityType,
    required this.activityDate,
    this.description,
    this.notes,
    this.quantity,
    this.unit,
    this.crop,
    required this.createdAt,
  });
}

@immutable
class ListMyFarmActivitiesFarmActivitiesCrop {
  final String name;
  final String type;
  ListMyFarmActivitiesFarmActivitiesCrop.fromJson(dynamic json):
  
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

    final ListMyFarmActivitiesFarmActivitiesCrop otherTyped = other as ListMyFarmActivitiesFarmActivitiesCrop;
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

  ListMyFarmActivitiesFarmActivitiesCrop({
    required this.name,
    required this.type,
  });
}

@immutable
class ListMyFarmActivitiesData {
  final List<ListMyFarmActivitiesFarmActivities> farmActivities;
  ListMyFarmActivitiesData.fromJson(dynamic json):
  
  farmActivities = (json['farmActivities'] as List<dynamic>)
        .map((e) => ListMyFarmActivitiesFarmActivities.fromJson(e))
        .toList();
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMyFarmActivitiesData otherTyped = other as ListMyFarmActivitiesData;
    return farmActivities == otherTyped.farmActivities;
    
  }
  @override
  int get hashCode => farmActivities.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['farmActivities'] = farmActivities.map((e) => e.toJson()).toList();
    return json;
  }

  ListMyFarmActivitiesData({
    required this.farmActivities,
  });
}

@immutable
class ListMyFarmActivitiesVariables {
  late final Optional<int>limit;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  ListMyFarmActivitiesVariables.fromJson(Map<String, dynamic> json) {
  
  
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

    final ListMyFarmActivitiesVariables otherTyped = other as ListMyFarmActivitiesVariables;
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

  ListMyFarmActivitiesVariables({
    required this.limit,
  });
}

