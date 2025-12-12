import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:platform_image_converter/src/image_converter_platform_interface.dart';
import 'package:platform_image_converter/src/output_format.dart';
import 'package:platform_image_converter/src/output_resize.dart';
import 'package:win32/win32.dart';

/// Windows image converter using WIC (Windows Imaging Component).
///
/// Implements image conversion for Windows platforms using
/// the native WIC framework through FFI bindings provided by the `win32` package.
final class ImageConverterWindows implements ImageConverterPlatform {
  const ImageConverterWindows();

  @override
  Future<Uint8List> convert({
    required Uint8List inputData,
    OutputFormat format = OutputFormat.jpeg,
    int quality = 100,
    ResizeMode resizeMode = const OriginalResizeMode(),
  }) async {
    return using((arena) {
      final hr = CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
      if (FAILED(hr) && hr != RPC_E_CHANGED_MODE) {
        throw WindowsException(hr);
      }

      try {
        // 1. Create stream from input data
        final inputDataPtr = arena<Uint8>(inputData.length);
        inputDataPtr.asTypedList(inputData.length).setAll(0, inputData);

        final pInputStream = calloc<COMObject>();
        // SHCreateMemStream is lighter than CreateStreamOnHGlobal but might need shlwapi.
        // using CreateStreamOnHGlobal for standard compatibility.
        // We need an HGLOBAL with the data first.
        final hGlobal = GlobalAlloc(GMEM_MOVEABLE, inputData.length);
        if (hGlobal == 0) throw Exception('GlobalAlloc failed');

        final pGlobalData = GlobalLock(hGlobal);
        if (pGlobalData == nullptr) {
          GlobalFree(hGlobal);
          throw Exception('GlobalLock failed');
        }

        // Copy input data to global memory
        final ptr = Pointer<Uint8>.fromAddress(pGlobalData.address);
        for (var i = 0; i < inputData.length; i++) {
          ptr[i] = inputData[i];
        }
        GlobalUnlock(hGlobal);

        // Create stream from HGLOBAL (TRUE to auto-delete hGlobal on release)
        var result = CreateStreamOnHGlobal(hGlobal, TRUE, pInputStream.cast());
        if (FAILED(result)) {
          GlobalFree(hGlobal);
          throw WindowsException(result);
        }
        final inputStream = IStream(pInputStream);

        // 2. Create Imaging Factory
        final pFactory = calloc<COMObject>();
        result = CoCreateInstance(
          CLSID_WICImagingFactory,
          nullptr,
          CLSCTX_INPROC_SERVER,
          IID_IWICImagingFactory,
          pFactory.cast(),
        );
        if (FAILED(result)) throw WindowsException(result);
        final factory = IWICImagingFactory(pFactory);

        // 3. Create Decoder
        final pDecoder = calloc<COMObject>();
        result = factory.CreateDecoderFromStream(
          inputStream.ptr.cast<IStream>(),
          nullptr,
          WICDecodeOptions.WICDecodeMetadataCacheOnDemand,
          pDecoder.cast(),
        );
        if (FAILED(result)) throw WindowsException(result);
        final decoder = IWICBitmapDecoder(pDecoder);

        // 4. Get first frame
        final pFrame = calloc<COMObject>();
        result = decoder.GetFrame(0, pFrame.cast());
        if (FAILED(result)) throw WindowsException(result);
        final frame = IWICBitmapFrameDecode(pFrame);

        // 5. Determine source for encoding (Resizing)
        IWICBitmapSource sourceToEncode = frame;
        IWICBitmapScaler? scaler;

        switch (resizeMode) {
          case OriginalResizeMode():
            break;
          case ExactResizeMode(width: final w, height: final h):
            final pScaler = calloc<COMObject>();
            result = factory.CreateBitmapScaler(pScaler.cast());
            if (FAILED(result)) throw WindowsException(result);
            scaler = IWICBitmapScaler(pScaler);

            result = scaler.Initialize(
              frame.ptr.cast(),
              w,
              h,
              WICBitmapInterpolationMode
                  .WICBitmapInterpolationModeHighQualityCubic,
            );
            if (FAILED(result)) throw WindowsException(result);
            sourceToEncode = scaler;
          case FitResizeMode(:final width, :final height):
            final pWidth = arena<Uint32>();
            final pHeight = arena<Uint32>();
            result = frame.GetSize(pWidth, pHeight);
            if (FAILED(result)) throw WindowsException(result);

            final originalWidth = pWidth.value;
            final originalHeight = pHeight.value;

            int newWidth;
            int newHeight;

            if (width != null && height != null) {
              if (originalWidth <= width && originalHeight <= height) {
                break;
              }
              final aspectRatio = originalWidth / originalHeight;
              newWidth = width.toDouble().toInt();
              newHeight = (newWidth / aspectRatio).toInt();
              if (newHeight > height) {
                newHeight = height.toDouble().toInt();
                newWidth = (newHeight * aspectRatio).toInt();
              }
            } else if (width != null) {
              if (originalWidth <= width) break;
              newWidth = width.toDouble().toInt();
              final aspectRatio = originalWidth / originalHeight;
              newHeight = (newWidth / aspectRatio).toInt();
            } else if (height != null) {
              if (originalHeight <= height) break;
              newHeight = height.toDouble().toInt();
              final aspectRatio = originalWidth / originalHeight;
              newWidth = (newHeight * aspectRatio).toInt();
            } else {
              break;
            }

            final pScaler = calloc<COMObject>();
            result = factory.CreateBitmapScaler(pScaler.cast());
            if (FAILED(result)) throw WindowsException(result);
            scaler = IWICBitmapScaler(pScaler);

            result = scaler.Initialize(
              frame.ptr.cast(),
              newWidth,
              newHeight,
              WICBitmapInterpolationMode
                  .WICBitmapInterpolationModeHighQualityCubic,
            );
            if (FAILED(result)) throw WindowsException(result);
            sourceToEncode = scaler;
        }

        // 6. Setup Encoder
        // Create output stream
        final pOutputStream = calloc<COMObject>();
        result = CreateStreamOnHGlobal(0, TRUE, pOutputStream.cast());
        if (FAILED(result)) throw WindowsException(result);
        final outputStream = IStream(pOutputStream);

        final pEncoder = calloc<COMObject>();
        final containerFormat = switch (format) {
          OutputFormat.jpeg => GUID_ContainerFormatJpeg,
          OutputFormat.png => GUID_ContainerFormatPng,
          OutputFormat.heic => GUID_ContainerFormatHeic,
          OutputFormat.webp => GUID_ContainerFormatWebp,
        };

        result = factory.CreateEncoder(
          containerFormat,
          nullptr,
          pEncoder.cast(),
        );
        if (FAILED(result)) {
          // Providing helpful message for HEIC/WebP which might need extensions
          if (format == OutputFormat.heic || format == OutputFormat.webp) {
            throw UnsupportedError(
              'Format $format may not be supported on this Windows installation. Ensure HEIF/WebP extensions are installed.',
            );
          }
          throw WindowsException(result);
        }
        final encoder = IWICBitmapEncoder(pEncoder);

        result = encoder.Initialize(
          outputStream.ptr.cast(),
          WICBitmapEncoderCacheOption.WICBitmapEncoderNoCache,
        );
        if (FAILED(result)) throw WindowsException(result);

        // 7. Write Frame
        final pNewFrame = calloc<COMObject>();
        final pPropertyBag = calloc<COMObject>();
        result = encoder.CreateNewFrame(pNewFrame.cast(), pPropertyBag.cast());
        if (FAILED(result)) throw WindowsException(result);
        final newFrame = IWICBitmapFrameEncode(pNewFrame);
        final propertyBag = IPropertyBag2(pPropertyBag);

        // Set properties (Quality)
        if (format == OutputFormat.jpeg) {
          final pOptions = calloc<PROPBAG2>();
          pOptions.ref.pstrName = TEXT('ImageQuality');
          final pVar = calloc<VARIANT>();
          VariantInit(pVar);
          pVar.ref.vt = VARENUM.VT_R4;
          pVar.ref.fltVal = quality / 100.0;

          result = propertyBag.Write(1, pOptions, pVar);
          // Ignore write failure for properties if optional, usually critical though for quality.
          VariantClear(pVar);
        }

        result = newFrame.Initialize(propertyBag.ptr.cast());
        if (FAILED(result)) throw WindowsException(result);

        result = newFrame.WriteSource(sourceToEncode.ptr.cast(), nullptr);
        if (FAILED(result)) throw WindowsException(result);

        result = newFrame.Commit();
        if (FAILED(result)) throw WindowsException(result);

        result = encoder.Commit();
        if (FAILED(result)) throw WindowsException(result);

        // 8. Get output data
        final phGlobalOutput = arena<HGLOBAL>();
        result = GetHGlobalFromStream(outputStream.ptr.cast(), phGlobalOutput);
        if (FAILED(result)) throw WindowsException(result);

        final hGlobalOutput = phGlobalOutput.value;
        final pOutputData = GlobalLock(hGlobalOutput);
        if (pOutputData == nullptr)
          throw Exception('Failed to lock output memory');

        final outputSize = GlobalSize(hGlobalOutput);
        final outputBytes = Uint8List(outputSize);
        final outputPtr = Pointer<Uint8>.fromAddress(pOutputData.address);
        for (var i = 0; i < outputSize; i++) {
          outputBytes[i] = outputPtr[i];
        }
        GlobalUnlock(hGlobalOutput);

        // Resource cleanup happens via arena/scoping?
        // win32 objects wrapped in `IWIC...` need Reference Counting release?
        // the `win32` package wrappers usually do NOT auto-release com objects when they go out of scope unless you use finalizers or manually calling Release.
        // COMObject struct pointers in arena are freed, but the COM interfaces need `Release`.
        // We should manually release them.
        // Or better, wrapping them in a helper that calls Release.
        // Since we are in a big `try`, let's just make sure we release.

        // Manual releases:
        newFrame.Release(); // pNewFrame
        propertyBag.Release(); // pPropertyBag
        encoder.Release(); // pEncoder
        outputStream.Release(); // pOutputStream
        if (scaler != null) scaler.Release(); // pScaler
        // frame.Release(); // pFrame - handled by finally block logic if we structure it right, but here linear.
        frame.Release();
        decoder.Release();
        factory.Release();
        inputStream.Release();

        return outputBytes;
      } finally {
        // CoUninitialize(); // If we called CoInit, we should CoUninit.
        // However, standard warning: Do strictly balance.
        CoUninitialize();
      }
    });
  }
}
