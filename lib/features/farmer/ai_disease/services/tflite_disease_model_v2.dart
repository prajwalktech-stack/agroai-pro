import 'dart:developer' as developer;
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'base_disease_model.dart';

/// Model type for optimization
enum ModelType {
  quantized, // 8-bit quantized (smallest, fastest)
  fp16, // 16-bit float (balanced)
  fp32, // 32-bit float (largest, most accurate)
}

/// TFLite Disease Detection Model V2
/// Supports multiple model types with proper preprocessing
class TFLiteDiseaseModelV2 implements BaseDiseaseModel {
  Interpreter? _interpreter;
  List<String>? _labels;
  final String modelPath;
  final String labelsPath;
  final ModelType modelType;

  @override
  final String name;

  TFLiteDiseaseModelV2({
    required this.modelPath,
    required this.labelsPath,
    required this.name,
    this.modelType = ModelType.quantized,
  });

  @override
  bool get isReady => _interpreter != null && _labels != null;

  @override
  Future<void> initialize() async {
    try {
      developer.log('🤖 Initializing $name model...');
      developer.log('   Path: $modelPath');

      // Load model with proper options
      final options = InterpreterOptions();
      if (modelType == ModelType.fp16 || modelType == ModelType.fp32) {
        options.threads = 4; // Use multiple threads for float models
      }

      _interpreter = await Interpreter.fromAsset(modelPath, options: options);

      developer.log('✅ Model loaded: $modelPath');

      // Log input/output details
      final inputTensors = _interpreter!.getInputTensors();
      final outputTensors = _interpreter!.getOutputTensors();

      developer.log('   Input shape: ${inputTensors[0].shape}');
      developer.log('   Input type: ${inputTensors[0].type}');
      developer.log('   Output shape: ${outputTensors[0].shape}');
      developer.log('   Output type: ${outputTensors[0].type}');

      // Load labels
      final labelsData = await rootBundle.loadString(labelsPath);
      _labels = labelsData.split('\n').where((l) => l.isNotEmpty).toList();
      developer.log('✅ Loaded ${_labels!.length} labels');

      developer.log('✅ $name initialized successfully');
    } catch (e) {
      developer.log('❌ Failed to initialize $name: $e');
      _interpreter = null;
      _labels = null;
      rethrow;
    }
  }

  @override
  Future<DiseaseDetection?> detectDisease(String imagePath) async {
    if (!isReady) {
      developer.log('⚠️ $name not initialized');
      return null;
    }

    try {
      final startTime = DateTime.now();
      developer.log('🔬 Starting disease detection with $name');
      developer.log('   Image: $imagePath');

      // Load and preprocess image
      final imageFile = File(imagePath);
      if (!await imageFile.exists()) {
        developer.log('❌ Image file does not exist: $imagePath');
        return null;
      }

      final bytes = await imageFile.readAsBytes();
      developer.log('   Loaded ${bytes.length} bytes');

      img.Image? image = img.decodeImage(bytes);

      if (image == null) {
        developer.log('❌ Failed to decode image for $name');
        return null;
      }

      developer.log('   Original image: ${image.width}x${image.height}');

      // Resize to 224x224 (model input size)
      image = img.copyResize(image, width: 224, height: 224);
      developer.log('   Resized to: ${image.width}x${image.height}');

      // Prepare input based on model type
      final input = _prepareInput(image);

      // Get output shape
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      final numClasses = outputShape[1];
      developer.log('   Output classes: $numClasses');

      // Prepare output buffer based on model type
      final output = _prepareOutput(numClasses);

      // Run inference
      final inferenceStart = DateTime.now();
      _interpreter!.run(input, output);
      final inferenceTime = DateTime.now()
          .difference(inferenceStart)
          .inMilliseconds;

      developer.log('⚡ $name inference: ${inferenceTime}ms');

      // Process output based on model type
      final probabilities = _processOutput(output, numClasses);

      // Find max prediction
      double maxProb = 0.0;
      int maxIndex = 0;
      for (int i = 0; i < probabilities.length && i < _labels!.length; i++) {
        if (probabilities[i] > maxProb) {
          maxProb = probabilities[i];
          maxIndex = i;
        }
      }

      final totalTime = DateTime.now().difference(startTime).inMilliseconds;
      developer.log('   Total time: ${totalTime}ms');
      developer.log(
        '   Prediction: ${_labels![maxIndex]} (${(maxProb * 100).toStringAsFixed(1)}%)',
      );

      return DiseaseDetection(
        label: _labels![maxIndex],
        confidence: maxProb,
        index: maxIndex,
        modelName: name,
      );
    } catch (e) {
      developer.log('❌ $name detection failed: $e');
      return null;
    }
  }

  /// Prepare input tensor based on model type
  dynamic _prepareInput(img.Image image) {
    switch (modelType) {
      case ModelType.quantized:
        // Quantized models expect uint8 [0-255]
        final input = List.generate(1 * 224 * 224 * 3, (index) {
          final pixel = index ~/ 3;
          final channel = index % 3;
          final y = pixel ~/ 224;
          final x = pixel % 224;
          final pixelValue = image.getPixel(x, y);

          switch (channel) {
            case 0:
              return pixelValue.r.toInt();
            case 1:
              return pixelValue.g.toInt();
            case 2:
              return pixelValue.b.toInt();
            default:
              return 0;
          }
        }).reshape([1, 224, 224, 3]);
        return input;

      case ModelType.fp16:
      case ModelType.fp32:
        // Float models expect normalized float32 [0.0-1.0]
        final input = List.generate(1 * 224 * 224 * 3, (index) {
          final pixel = index ~/ 3;
          final channel = index % 3;
          final y = pixel ~/ 224;
          final x = pixel % 224;
          final pixelValue = image.getPixel(x, y);

          switch (channel) {
            case 0:
              return pixelValue.r / 255.0;
            case 1:
              return pixelValue.g / 255.0;
            case 2:
              return pixelValue.b / 255.0;
            default:
              return 0.0;
          }
        }).reshape([1, 224, 224, 3]);
        return input;
    }
  }

  /// Prepare output buffer
  dynamic _prepareOutput(int numClasses) {
    switch (modelType) {
      case ModelType.quantized:
        // Quantized models output uint8
        return List.filled(1 * numClasses, 0).reshape([1, numClasses]);

      case ModelType.fp16:
      case ModelType.fp32:
        // Float models output float32
        return List.filled(1 * numClasses, 0.0).reshape([1, numClasses]);
    }
  }

  /// Process output and convert to probabilities
  List<double> _processOutput(dynamic output, int numClasses) {
    final flatOutput = output[0] as List;

    switch (modelType) {
      case ModelType.quantized:
        // Quantized output needs dequantization
        return List.generate(numClasses, (i) {
          final value = flatOutput[i] as int;
          return value / 255.0; // Dequantize from uint8
        });

      case ModelType.fp16:
      case ModelType.fp32:
        // Float output is already in probability range
        return List.generate(numClasses, (i) => flatOutput[i] as double);
    }
  }

  @override
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _labels = null;
    developer.log('🗑️ $name disposed');
  }
}

/// Extension to reshape lists (helper for TFLite tensors)
extension ListReshape<T> on List<T> {
  List reshape(List<int> shape) {
    if (shape.length == 1) {
      assert(length == shape[0]);
      return this;
    }

    final result = <List>[];
    final size = shape.sublist(1).reduce((a, b) => a * b);

    for (var i = 0; i < shape[0]; i++) {
      result.add(sublist(i * size, (i + 1) * size).reshape(shape.sublist(1)));
    }

    return result;
  }
}
