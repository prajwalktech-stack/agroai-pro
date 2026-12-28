// Platform-aware conditional import
// This file automatically uses the correct implementation based on platform

export 'tflite_disease_model_stub.dart'
    if (dart.library.io) 'tflite_disease_model.dart';
