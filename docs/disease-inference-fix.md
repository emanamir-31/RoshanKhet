# Disease inference contract

The disease integration has been replaced with the supplied MobileNetV3Large export. See [the current integration documentation](disease-model-integration.md) for artifact names, settings, and reproduction commands.

Runtime class order comes directly from `class_names.json`, and tensor dimensions are validated against `metadata.json`. The old optimized model, manifest, calibration files, and class-specific threshold assumptions are removed.

Image preparation performs EXIF correction, RGB conversion, bilinear resizing to 224 by 224, and float32 conversion. Pixel values remain in the 0 to 255 range because normalization is inside the network. The output already contains softmax probabilities; the API never applies a second softmax or replaces argmax with a guessed disease.

The model SHA-256 identifies every stored scan's model version. Application confidence and top-two margin policies remain configurable. The 15 classes map to the existing disease references and recommendations; uploaded scans and history use the established mobile API contract.

The supplied metrics are experimental and non-independent. See [the current inference evaluation](disease-validation-report.md) for results reproduced through the application provider. Non-wheat recognition uses the separately configured Google Gemini relevance validator and remains outside this classifier's output classes. Uncertain or unavailable validation skips disease inference and blocks diagnoses. See [wheat validation setup](wheat-relevance-validator.md).
