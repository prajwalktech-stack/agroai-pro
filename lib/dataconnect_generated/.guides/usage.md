# Basic Usage

```dart
ExampleConnector.instance.UpsertUserProfile(upsertUserProfileVariables).execute();
ExampleConnector.instance.CreateCrop(createCropVariables).execute();
ExampleConnector.instance.RecordFarmActivity(recordFarmActivityVariables).execute();
ExampleConnector.instance.SaveDiseaseDetection(saveDiseaseDetectionVariables).execute();
ExampleConnector.instance.CreateMarketListing(createMarketListingVariables).execute();
ExampleConnector.instance.CreateForumPost(createForumPostVariables).execute();
ExampleConnector.instance.GetMyProfile().execute();
ExampleConnector.instance.ListCrops(listCropsVariables).execute();
ExampleConnector.instance.ListMyFarmActivities(listMyFarmActivitiesVariables).execute();
ExampleConnector.instance.ListMyDiseaseDetections(listMyDiseaseDetectionsVariables).execute();

```

## Optional Fields

Some operations may have optional fields. In these cases, the Flutter SDK exposes a builder method, and will have to be set separately.

Optional fields can be discovered based on classes that have `Optional` object types.

This is an example of a mutation with an optional field:

```dart
await ExampleConnector.instance.ListForumPosts({ ... })
.limit(...)
.execute();
```

Note: the above example is a mutation, but the same logic applies to query operations as well. Additionally, `createMovie` is an example, and may not be available to the user.

