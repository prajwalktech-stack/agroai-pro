part of 'generated.dart';

class RecordFarmActivityVariablesBuilder {
  String activityType;
  DateTime activityDate;
  Optional<String> _cropId = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _livestockId = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _description = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _notes = Optional.optional(nativeFromJson, nativeToJson);
  Optional<double> _quantity = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _unit = Optional.optional(nativeFromJson, nativeToJson);

  final FirebaseDataConnect _dataConnect;  RecordFarmActivityVariablesBuilder cropId(String? t) {
   _cropId.value = t;
   return this;
  }
  RecordFarmActivityVariablesBuilder livestockId(String? t) {
   _livestockId.value = t;
   return this;
  }
  RecordFarmActivityVariablesBuilder description(String? t) {
   _description.value = t;
   return this;
  }
  RecordFarmActivityVariablesBuilder notes(String? t) {
   _notes.value = t;
   return this;
  }
  RecordFarmActivityVariablesBuilder quantity(double? t) {
   _quantity.value = t;
   return this;
  }
  RecordFarmActivityVariablesBuilder unit(String? t) {
   _unit.value = t;
   return this;
  }

  RecordFarmActivityVariablesBuilder(this._dataConnect, {required  this.activityType,required  this.activityDate,});
  Deserializer<RecordFarmActivityData> dataDeserializer = (dynamic json)  => RecordFarmActivityData.fromJson(jsonDecode(json));
  Serializer<RecordFarmActivityVariables> varsSerializer = (RecordFarmActivityVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<RecordFarmActivityData, RecordFarmActivityVariables>> execute() {
    return ref().execute();
  }

  MutationRef<RecordFarmActivityData, RecordFarmActivityVariables> ref() {
    RecordFarmActivityVariables vars= RecordFarmActivityVariables(activityType: activityType,activityDate: activityDate,cropId: _cropId,livestockId: _livestockId,description: _description,notes: _notes,quantity: _quantity,unit: _unit,);
    return _dataConnect.mutation("RecordFarmActivity", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class RecordFarmActivityFarmActivityInsert {
  final String id;
  RecordFarmActivityFarmActivityInsert.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final RecordFarmActivityFarmActivityInsert otherTyped = other as RecordFarmActivityFarmActivityInsert;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  RecordFarmActivityFarmActivityInsert({
    required this.id,
  });
}

@immutable
class RecordFarmActivityData {
  final RecordFarmActivityFarmActivityInsert farmActivity_insert;
  RecordFarmActivityData.fromJson(dynamic json):
  
  farmActivity_insert = RecordFarmActivityFarmActivityInsert.fromJson(json['farmActivity_insert']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final RecordFarmActivityData otherTyped = other as RecordFarmActivityData;
    return farmActivity_insert == otherTyped.farmActivity_insert;
    
  }
  @override
  int get hashCode => farmActivity_insert.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['farmActivity_insert'] = farmActivity_insert.toJson();
    return json;
  }

  RecordFarmActivityData({
    required this.farmActivity_insert,
  });
}

@immutable
class RecordFarmActivityVariables {
  final String activityType;
  final DateTime activityDate;
  late final Optional<String>cropId;
  late final Optional<String>livestockId;
  late final Optional<String>description;
  late final Optional<String>notes;
  late final Optional<double>quantity;
  late final Optional<String>unit;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  RecordFarmActivityVariables.fromJson(Map<String, dynamic> json):
  
  activityType = nativeFromJson<String>(json['activityType']),
  activityDate = nativeFromJson<DateTime>(json['activityDate']) {
  
  
  
  
    cropId = Optional.optional(nativeFromJson, nativeToJson);
    cropId.value = json['cropId'] == null ? null : nativeFromJson<String>(json['cropId']);
  
  
    livestockId = Optional.optional(nativeFromJson, nativeToJson);
    livestockId.value = json['livestockId'] == null ? null : nativeFromJson<String>(json['livestockId']);
  
  
    description = Optional.optional(nativeFromJson, nativeToJson);
    description.value = json['description'] == null ? null : nativeFromJson<String>(json['description']);
  
  
    notes = Optional.optional(nativeFromJson, nativeToJson);
    notes.value = json['notes'] == null ? null : nativeFromJson<String>(json['notes']);
  
  
    quantity = Optional.optional(nativeFromJson, nativeToJson);
    quantity.value = json['quantity'] == null ? null : nativeFromJson<double>(json['quantity']);
  
  
    unit = Optional.optional(nativeFromJson, nativeToJson);
    unit.value = json['unit'] == null ? null : nativeFromJson<String>(json['unit']);
  
  }
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final RecordFarmActivityVariables otherTyped = other as RecordFarmActivityVariables;
    return activityType == otherTyped.activityType && 
    activityDate == otherTyped.activityDate && 
    cropId == otherTyped.cropId && 
    livestockId == otherTyped.livestockId && 
    description == otherTyped.description && 
    notes == otherTyped.notes && 
    quantity == otherTyped.quantity && 
    unit == otherTyped.unit;
    
  }
  @override
  int get hashCode => Object.hashAll([activityType.hashCode, activityDate.hashCode, cropId.hashCode, livestockId.hashCode, description.hashCode, notes.hashCode, quantity.hashCode, unit.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['activityType'] = nativeToJson<String>(activityType);
    json['activityDate'] = nativeToJson<DateTime>(activityDate);
    if(cropId.state == OptionalState.set) {
      json['cropId'] = cropId.toJson();
    }
    if(livestockId.state == OptionalState.set) {
      json['livestockId'] = livestockId.toJson();
    }
    if(description.state == OptionalState.set) {
      json['description'] = description.toJson();
    }
    if(notes.state == OptionalState.set) {
      json['notes'] = notes.toJson();
    }
    if(quantity.state == OptionalState.set) {
      json['quantity'] = quantity.toJson();
    }
    if(unit.state == OptionalState.set) {
      json['unit'] = unit.toJson();
    }
    return json;
  }

  RecordFarmActivityVariables({
    required this.activityType,
    required this.activityDate,
    required this.cropId,
    required this.livestockId,
    required this.description,
    required this.notes,
    required this.quantity,
    required this.unit,
  });
}

