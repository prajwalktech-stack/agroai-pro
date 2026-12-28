# dataconnect_generated SDK

## Installation
```sh
flutter pub get firebase_data_connect
flutterfire configure
```
For more information, see [Flutter for Firebase installation documentation](https://firebase.google.com/docs/data-connect/flutter-sdk#use-core).

## Data Connect instance
Each connector creates a static class, with an instance of the `DataConnect` class that can be used to connect to your Data Connect backend and call operations.

### Connecting to the emulator

```dart
String host = 'localhost'; // or your host name
int port = 9399; // or your port number
ExampleConnector.instance.dataConnect.useDataConnectEmulator(host, port);
```

You can also call queries and mutations by using the connector class.
## Queries

### GetMyProfile
#### Required Arguments
```dart
// No required arguments
ExampleConnector.instance.getMyProfile().execute();
```



#### Return Type
`execute()` returns a `QueryResult<GetMyProfileData, void>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

/// Result of a query request. Created to hold extra variables in the future.
class QueryResult<Data, Variables> extends OperationResult<Data, Variables> {
  QueryResult(super.dataConnect, super.data, super.ref);
}

final result = await ExampleConnector.instance.getMyProfile();
GetMyProfileData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
final ref = ExampleConnector.instance.getMyProfile().ref();
ref.execute();

ref.subscribe(...);
```


### ListCrops
#### Required Arguments
```dart
// No required arguments
ExampleConnector.instance.listCrops().execute();
```

#### Optional Arguments
We return a builder for each query. For ListCrops, we created `ListCropsBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class ListCropsVariablesBuilder {
  ...
 
  ListCropsVariablesBuilder limit(int? t) {
   _limit.value = t;
   return this;
  }

  ...
}
ExampleConnector.instance.listCrops()
.limit(limit)
.execute();
```

#### Return Type
`execute()` returns a `QueryResult<ListCropsData, ListCropsVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

/// Result of a query request. Created to hold extra variables in the future.
class QueryResult<Data, Variables> extends OperationResult<Data, Variables> {
  QueryResult(super.dataConnect, super.data, super.ref);
}

final result = await ExampleConnector.instance.listCrops();
ListCropsData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
final ref = ExampleConnector.instance.listCrops().ref();
ref.execute();

ref.subscribe(...);
```


### ListMyFarmActivities
#### Required Arguments
```dart
// No required arguments
ExampleConnector.instance.listMyFarmActivities().execute();
```

#### Optional Arguments
We return a builder for each query. For ListMyFarmActivities, we created `ListMyFarmActivitiesBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class ListMyFarmActivitiesVariablesBuilder {
  ...
 
  ListMyFarmActivitiesVariablesBuilder limit(int? t) {
   _limit.value = t;
   return this;
  }

  ...
}
ExampleConnector.instance.listMyFarmActivities()
.limit(limit)
.execute();
```

#### Return Type
`execute()` returns a `QueryResult<ListMyFarmActivitiesData, ListMyFarmActivitiesVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

/// Result of a query request. Created to hold extra variables in the future.
class QueryResult<Data, Variables> extends OperationResult<Data, Variables> {
  QueryResult(super.dataConnect, super.data, super.ref);
}

final result = await ExampleConnector.instance.listMyFarmActivities();
ListMyFarmActivitiesData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
final ref = ExampleConnector.instance.listMyFarmActivities().ref();
ref.execute();

ref.subscribe(...);
```


### ListMyDiseaseDetections
#### Required Arguments
```dart
// No required arguments
ExampleConnector.instance.listMyDiseaseDetections().execute();
```

#### Optional Arguments
We return a builder for each query. For ListMyDiseaseDetections, we created `ListMyDiseaseDetectionsBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class ListMyDiseaseDetectionsVariablesBuilder {
  ...
 
  ListMyDiseaseDetectionsVariablesBuilder limit(int? t) {
   _limit.value = t;
   return this;
  }

  ...
}
ExampleConnector.instance.listMyDiseaseDetections()
.limit(limit)
.execute();
```

#### Return Type
`execute()` returns a `QueryResult<ListMyDiseaseDetectionsData, ListMyDiseaseDetectionsVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

/// Result of a query request. Created to hold extra variables in the future.
class QueryResult<Data, Variables> extends OperationResult<Data, Variables> {
  QueryResult(super.dataConnect, super.data, super.ref);
}

final result = await ExampleConnector.instance.listMyDiseaseDetections();
ListMyDiseaseDetectionsData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
final ref = ExampleConnector.instance.listMyDiseaseDetections().ref();
ref.execute();

ref.subscribe(...);
```


### ListMarketplace
#### Required Arguments
```dart
// No required arguments
ExampleConnector.instance.listMarketplace().execute();
```

#### Optional Arguments
We return a builder for each query. For ListMarketplace, we created `ListMarketplaceBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class ListMarketplaceVariablesBuilder {
  ...
 
  ListMarketplaceVariablesBuilder category(String? t) {
   _category.value = t;
   return this;
  }
  ListMarketplaceVariablesBuilder limit(int? t) {
   _limit.value = t;
   return this;
  }

  ...
}
ExampleConnector.instance.listMarketplace()
.category(category)
.limit(limit)
.execute();
```

#### Return Type
`execute()` returns a `QueryResult<ListMarketplaceData, ListMarketplaceVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

/// Result of a query request. Created to hold extra variables in the future.
class QueryResult<Data, Variables> extends OperationResult<Data, Variables> {
  QueryResult(super.dataConnect, super.data, super.ref);
}

final result = await ExampleConnector.instance.listMarketplace();
ListMarketplaceData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
final ref = ExampleConnector.instance.listMarketplace().ref();
ref.execute();

ref.subscribe(...);
```


### ListForumPosts
#### Required Arguments
```dart
// No required arguments
ExampleConnector.instance.listForumPosts().execute();
```

#### Optional Arguments
We return a builder for each query. For ListForumPosts, we created `ListForumPostsBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class ListForumPostsVariablesBuilder {
  ...
 
  ListForumPostsVariablesBuilder limit(int? t) {
   _limit.value = t;
   return this;
  }

  ...
}
ExampleConnector.instance.listForumPosts()
.limit(limit)
.execute();
```

#### Return Type
`execute()` returns a `QueryResult<ListForumPostsData, ListForumPostsVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

/// Result of a query request. Created to hold extra variables in the future.
class QueryResult<Data, Variables> extends OperationResult<Data, Variables> {
  QueryResult(super.dataConnect, super.data, super.ref);
}

final result = await ExampleConnector.instance.listForumPosts();
ListForumPostsData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
final ref = ExampleConnector.instance.listForumPosts().ref();
ref.execute();

ref.subscribe(...);
```

## Mutations

### UpsertUserProfile
#### Required Arguments
```dart
String username = ...;
String email = ...;
String passwordHash = ...;
String role = ...;
ExampleConnector.instance.upsertUserProfile(
  username: username,
  email: email,
  passwordHash: passwordHash,
  role: role,
).execute();
```

#### Optional Arguments
We return a builder for each query. For UpsertUserProfile, we created `UpsertUserProfileBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class UpsertUserProfileVariablesBuilder {
  ...
   UpsertUserProfileVariablesBuilder displayName(String? t) {
   _displayName.value = t;
   return this;
  }
  UpsertUserProfileVariablesBuilder profilePictureUrl(String? t) {
   _profilePictureUrl.value = t;
   return this;
  }
  UpsertUserProfileVariablesBuilder bio(String? t) {
   _bio.value = t;
   return this;
  }
  UpsertUserProfileVariablesBuilder preferredLanguage(String? t) {
   _preferredLanguage.value = t;
   return this;
  }
  UpsertUserProfileVariablesBuilder location(String? t) {
   _location.value = t;
   return this;
  }

  ...
}
ExampleConnector.instance.upsertUserProfile(
  username: username,
  email: email,
  passwordHash: passwordHash,
  role: role,
)
.displayName(displayName)
.profilePictureUrl(profilePictureUrl)
.bio(bio)
.preferredLanguage(preferredLanguage)
.location(location)
.execute();
```

#### Return Type
`execute()` returns a `OperationResult<UpsertUserProfileData, UpsertUserProfileVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExampleConnector.instance.upsertUserProfile(
  username: username,
  email: email,
  passwordHash: passwordHash,
  role: role,
);
UpsertUserProfileData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String username = ...;
String email = ...;
String passwordHash = ...;
String role = ...;

final ref = ExampleConnector.instance.upsertUserProfile(
  username: username,
  email: email,
  passwordHash: passwordHash,
  role: role,
).ref();
ref.execute();
```


### CreateCrop
#### Required Arguments
```dart
String name = ...;
String type = ...;
ExampleConnector.instance.createCrop(
  name: name,
  type: type,
).execute();
```

#### Optional Arguments
We return a builder for each query. For CreateCrop, we created `CreateCropBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class CreateCropVariablesBuilder {
  ...
   CreateCropVariablesBuilder description(String? t) {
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

  ...
}
ExampleConnector.instance.createCrop(
  name: name,
  type: type,
)
.description(description)
.idealGrowingConditions(idealGrowingConditions)
.commonDiseases(commonDiseases)
.execute();
```

#### Return Type
`execute()` returns a `OperationResult<CreateCropData, CreateCropVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExampleConnector.instance.createCrop(
  name: name,
  type: type,
);
CreateCropData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String name = ...;
String type = ...;

final ref = ExampleConnector.instance.createCrop(
  name: name,
  type: type,
).ref();
ref.execute();
```


### RecordFarmActivity
#### Required Arguments
```dart
String activityType = ...;
DateTime activityDate = ...;
ExampleConnector.instance.recordFarmActivity(
  activityType: activityType,
  activityDate: activityDate,
).execute();
```

#### Optional Arguments
We return a builder for each query. For RecordFarmActivity, we created `RecordFarmActivityBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class RecordFarmActivityVariablesBuilder {
  ...
   RecordFarmActivityVariablesBuilder cropId(String? t) {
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

  ...
}
ExampleConnector.instance.recordFarmActivity(
  activityType: activityType,
  activityDate: activityDate,
)
.cropId(cropId)
.livestockId(livestockId)
.description(description)
.notes(notes)
.quantity(quantity)
.unit(unit)
.execute();
```

#### Return Type
`execute()` returns a `OperationResult<RecordFarmActivityData, RecordFarmActivityVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExampleConnector.instance.recordFarmActivity(
  activityType: activityType,
  activityDate: activityDate,
);
RecordFarmActivityData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String activityType = ...;
DateTime activityDate = ...;

final ref = ExampleConnector.instance.recordFarmActivity(
  activityType: activityType,
  activityDate: activityDate,
).ref();
ref.execute();
```


### SaveDiseaseDetection
#### Required Arguments
```dart
String imageUrl = ...;
String detectedDisease = ...;
double confidenceScore = ...;
DateTime detectionDate = ...;
String cropId = ...;
ExampleConnector.instance.saveDiseaseDetection(
  imageUrl: imageUrl,
  detectedDisease: detectedDisease,
  confidenceScore: confidenceScore,
  detectionDate: detectionDate,
  cropId: cropId,
).execute();
```

#### Optional Arguments
We return a builder for each query. For SaveDiseaseDetection, we created `SaveDiseaseDetectionBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class SaveDiseaseDetectionVariablesBuilder {
  ...
   SaveDiseaseDetectionVariablesBuilder recommendedTreatment(String? t) {
   _recommendedTreatment.value = t;
   return this;
  }
  SaveDiseaseDetectionVariablesBuilder notes(String? t) {
   _notes.value = t;
   return this;
  }

  ...
}
ExampleConnector.instance.saveDiseaseDetection(
  imageUrl: imageUrl,
  detectedDisease: detectedDisease,
  confidenceScore: confidenceScore,
  detectionDate: detectionDate,
  cropId: cropId,
)
.recommendedTreatment(recommendedTreatment)
.notes(notes)
.execute();
```

#### Return Type
`execute()` returns a `OperationResult<SaveDiseaseDetectionData, SaveDiseaseDetectionVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExampleConnector.instance.saveDiseaseDetection(
  imageUrl: imageUrl,
  detectedDisease: detectedDisease,
  confidenceScore: confidenceScore,
  detectionDate: detectionDate,
  cropId: cropId,
);
SaveDiseaseDetectionData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String imageUrl = ...;
String detectedDisease = ...;
double confidenceScore = ...;
DateTime detectionDate = ...;
String cropId = ...;

final ref = ExampleConnector.instance.saveDiseaseDetection(
  imageUrl: imageUrl,
  detectedDisease: detectedDisease,
  confidenceScore: confidenceScore,
  detectionDate: detectionDate,
  cropId: cropId,
).ref();
ref.execute();
```


### CreateMarketListing
#### Required Arguments
```dart
String title = ...;
String description = ...;
String category = ...;
double price = ...;
String currency = ...;
String status = ...;
ExampleConnector.instance.createMarketListing(
  title: title,
  description: description,
  category: category,
  price: price,
  currency: currency,
  status: status,
).execute();
```

#### Optional Arguments
We return a builder for each query. For CreateMarketListing, we created `CreateMarketListingBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class CreateMarketListingVariablesBuilder {
  ...
   CreateMarketListingVariablesBuilder imageUrls(List<String>? t) {
   _imageUrls.value = t;
   return this;
  }
  CreateMarketListingVariablesBuilder location(String? t) {
   _location.value = t;
   return this;
  }
  CreateMarketListingVariablesBuilder contactInfo(String? t) {
   _contactInfo.value = t;
   return this;
  }

  ...
}
ExampleConnector.instance.createMarketListing(
  title: title,
  description: description,
  category: category,
  price: price,
  currency: currency,
  status: status,
)
.imageUrls(imageUrls)
.location(location)
.contactInfo(contactInfo)
.execute();
```

#### Return Type
`execute()` returns a `OperationResult<CreateMarketListingData, CreateMarketListingVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExampleConnector.instance.createMarketListing(
  title: title,
  description: description,
  category: category,
  price: price,
  currency: currency,
  status: status,
);
CreateMarketListingData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String title = ...;
String description = ...;
String category = ...;
double price = ...;
String currency = ...;
String status = ...;

final ref = ExampleConnector.instance.createMarketListing(
  title: title,
  description: description,
  category: category,
  price: price,
  currency: currency,
  status: status,
).ref();
ref.execute();
```


### CreateForumPost
#### Required Arguments
```dart
String title = ...;
String content = ...;
ExampleConnector.instance.createForumPost(
  title: title,
  content: content,
).execute();
```

#### Optional Arguments
We return a builder for each query. For CreateForumPost, we created `CreateForumPostBuilder`. For queries and mutations with optional parameters, we return a builder class.
The builder pattern allows Data Connect to distinguish between fields that haven't been set and fields that have been set to null. A field can be set by calling its respective setter method like below:
```dart
class CreateForumPostVariablesBuilder {
  ...
   CreateForumPostVariablesBuilder parentPostId(String? t) {
   _parentPostId.value = t;
   return this;
  }
  CreateForumPostVariablesBuilder tags(List<String>? t) {
   _tags.value = t;
   return this;
  }

  ...
}
ExampleConnector.instance.createForumPost(
  title: title,
  content: content,
)
.parentPostId(parentPostId)
.tags(tags)
.execute();
```

#### Return Type
`execute()` returns a `OperationResult<CreateForumPostData, CreateForumPostVariables>`
```dart
/// Result of an Operation Request (query/mutation).
class OperationResult<Data, Variables> {
  OperationResult(this.dataConnect, this.data, this.ref);
  Data data;
  OperationRef<Data, Variables> ref;
  FirebaseDataConnect dataConnect;
}

final result = await ExampleConnector.instance.createForumPost(
  title: title,
  content: content,
);
CreateForumPostData data = result.data;
final ref = result.ref;
```

#### Getting the Ref
Each builder returns an `execute` function, which is a helper function that creates a `Ref` object, and executes the underlying operation.
An example of how to use the `Ref` object is shown below:
```dart
String title = ...;
String content = ...;

final ref = ExampleConnector.instance.createForumPost(
  title: title,
  content: content,
).ref();
ref.execute();
```

