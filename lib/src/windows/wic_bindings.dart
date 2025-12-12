import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

// Type definitions
typedef HGLOBAL = IntPtr;

// GUIDs
const CLSID_WICImagingFactory = '{ec5ec8a9-c395-4314-9c77-54d7a935ff70}';
const IID_IWICImagingFactory = '{ec5ec8a9-c395-4314-9c77-54d7a935ff70}';
const IID_IWICBitmapDecoder = '{9edde9e7-8dee-47ea-99df-e6faf2ed44bf}';
const IID_IWICBitmapFrameDecode = '{3b16811b-6a43-4ec9-a813-3d930c13b940}';
const IID_IWICBitmapScaler = '{00000301-a8f2-4999-9631-561881856484}';
const IID_IWICBitmapEncoder = '{00000103-a8f2-4999-9631-561881856484}';
const IID_IWICBitmapFrameEncode = '{00000105-a8f2-4999-9631-561881856484}';
const IID_IPropertyBag2 = '{22f55882-280b-11d0-a8a9-00a0c90c2004}';

const GUID_ContainerFormatJpeg = '{19e4a5aa-5662-4fc5-a0c0-1758028e1057}';
const GUID_ContainerFormatPng = '{1b7cfaf2-17a5-4d61-b220-3022e52ce497}';
const GUID_ContainerFormatHeic = '{e1e62521-6787-405b-a339-500715b5763f}';
const GUID_ContainerFormatWebp = '{e094b0e2-4402-45ff-b106-6924f0612258}';

// Enums / Constants
abstract class WICDecodeOptions {
  static const WICDecodeMetadataCacheOnDemand = 0x00000000;
  static const WICDecodeMetadataCacheOnLoad = 0x00000001;
}

abstract class WICBitmapInterpolationMode {
  static const WICBitmapInterpolationModeNearestNeighbor = 0x00000000;
  static const WICBitmapInterpolationModeLinear = 0x00000001;
  static const WICBitmapInterpolationModeCubic = 0x00000002;
  static const WICBitmapInterpolationModeFant = 0x00000003;
  static const WICBitmapInterpolationModeHighQualityCubic = 0x00000004;
}

abstract class WICBitmapEncoderCacheOption {
  static const WICBitmapEncoderCacheInMemory = 0x00000000;
  static const WICBitmapEncoderCacheTempFile = 0x00000001;
  static const WICBitmapEncoderNoCache = 0x00000002;
}

// Structs
base class PROPBAG2 extends Struct {
  @Uint32()
  external int dwType;

  @Uint16()
  external int vt;

  @Uint16()
  external int cfType;

  @Uint32()
  external int dwHint;

  external Pointer<Utf16> pstrName;

  external GUID clsid;
}

// Interfaces

/// IWICImagingFactory
class IWICImagingFactory extends IUnknown {
  IWICImagingFactory(super.ptr);

  static const IID = IID_IWICImagingFactory;

  int CreateDecoderFromStream(
    Pointer<COMObject> pIStream,
    Pointer<GUID> pguidVendor,
    int metadataOptions,
    Pointer<Pointer<COMObject>> ppIDecoder,
  ) => ptr.ref.vtable
      .elementAt(4)
      .cast<
        Pointer<
          NativeFunction<
            Int32 Function(
              Pointer,
              Pointer<COMObject> pIStream,
              Pointer<GUID> pguidVendor,
              Uint32 metadataOptions,
              Pointer<Pointer<COMObject>> ppIDecoder,
            )
          >
        >
      >()
      .value
      .asFunction<
        int Function(
          Pointer,
          Pointer<COMObject> pIStream,
          Pointer<GUID> pguidVendor,
          int metadataOptions,
          Pointer<Pointer<COMObject>> ppIDecoder,
        )
      >()(ptr.ref.lpVtbl, pIStream, pguidVendor, metadataOptions, ppIDecoder);

  int CreateEncoder(
    Pointer<GUID> guidContainerFormat,
    Pointer<GUID> pguidVendor,
    Pointer<Pointer<COMObject>> ppIEncoder,
  ) => ptr.ref.vtable
      .elementAt(8)
      .cast<
        Pointer<
          NativeFunction<
            Int32 Function(
              Pointer,
              Pointer<GUID> guidContainerFormat,
              Pointer<GUID> pguidVendor,
              Pointer<Pointer<COMObject>> ppIEncoder,
            )
          >
        >
      >()
      .value
      .asFunction<
        int Function(
          Pointer,
          Pointer<GUID> guidContainerFormat,
          Pointer<GUID> pguidVendor,
          Pointer<Pointer<COMObject>> ppIEncoder,
        )
      >()(ptr.ref.lpVtbl, guidContainerFormat, pguidVendor, ppIEncoder);

  int CreateBitmapScaler(Pointer<Pointer<COMObject>> ppIBitmapScaler) => ptr
      .ref
      .vtable
      .elementAt(11)
      .cast<
        Pointer<
          NativeFunction<
            Int32 Function(Pointer, Pointer<Pointer<COMObject>> ppIBitmapScaler)
          >
        >
      >()
      .value
      .asFunction<
        int Function(Pointer, Pointer<Pointer<COMObject>> ppIBitmapScaler)
      >()(ptr.ref.lpVtbl, ppIBitmapScaler);
}

// IWICBitmapSource
class IWICBitmapSource extends IUnknown {
  IWICBitmapSource(super.ptr);

  int GetSize(Pointer<Uint32> puiWidth, Pointer<Uint32> puiHeight) => ptr
      .ref
      .vtable
      .elementAt(3)
      .cast<
        Pointer<
          NativeFunction<
            Int32 Function(
              Pointer,
              Pointer<Uint32> puiWidth,
              Pointer<Uint32> puiHeight,
            )
          >
        >
      >()
      .value
      .asFunction<
        int Function(
          Pointer,
          Pointer<Uint32> puiWidth,
          Pointer<Uint32> puiHeight,
        )
      >()(ptr.ref.lpVtbl, puiWidth, puiHeight);
}

// IWICBitmapDecoder
class IWICBitmapDecoder extends IUnknown {
  IWICBitmapDecoder(super.ptr);

  int GetFrame(int index, Pointer<Pointer<COMObject>> ppIBitmapFrame) => ptr
      .ref
      .vtable
      .elementAt(13)
      .cast<
        Pointer<
          NativeFunction<
            Int32 Function(
              Pointer,
              Uint32 index,
              Pointer<Pointer<COMObject>> ppIBitmapFrame,
            )
          >
        >
      >()
      .value
      .asFunction<
        int Function(
          Pointer,
          int index,
          Pointer<Pointer<COMObject>> ppIBitmapFrame,
        )
      >()(ptr.ref.lpVtbl, index, ppIBitmapFrame);
}

// IWICBitmapFrameDecode
class IWICBitmapFrameDecode extends IWICBitmapSource {
  IWICBitmapFrameDecode(super.ptr);
  // Extends Source, no extra methods needed for this implementation
}

// IWICBitmapScaler
class IWICBitmapScaler extends IWICBitmapSource {
  IWICBitmapScaler(super.ptr);

  int Initialize(
    Pointer<COMObject> pISource,
    int uiWidth,
    int uiHeight,
    int mode,
  ) => ptr.ref.vtable
      .elementAt(8)
      .cast<
        Pointer<
          NativeFunction<
            Int32 Function(
              Pointer,
              Pointer<COMObject> pISource,
              Uint32 uiWidth,
              Uint32 uiHeight,
              Uint32 mode,
            )
          >
        >
      >()
      .value
      .asFunction<
        int Function(
          Pointer,
          Pointer<COMObject> pISource,
          int uiWidth,
          int uiHeight,
          int mode,
        )
      >()(ptr.ref.lpVtbl, pISource, uiWidth, uiHeight, mode);
}

// IWICBitmapEncoder
class IWICBitmapEncoder extends IUnknown {
  IWICBitmapEncoder(super.ptr);

  int Initialize(Pointer<COMObject> pIStream, int cacheOption) => ptr.ref.vtable
      .elementAt(3)
      .cast<
        Pointer<
          NativeFunction<
            Int32 Function(
              Pointer,
              Pointer<COMObject> pIStream,
              Uint32 cacheOption,
            )
          >
        >
      >()
      .value
      .asFunction<
        int Function(Pointer, Pointer<COMObject> pIStream, int cacheOption)
      >()(ptr.ref.lpVtbl, pIStream, cacheOption);

  int CreateNewFrame(
    Pointer<Pointer<COMObject>> ppIFrameEncode,
    Pointer<Pointer<COMObject>> ppIEncoderOptions,
  ) => ptr.ref.vtable
      .elementAt(10)
      .cast<
        Pointer<
          NativeFunction<
            Int32 Function(
              Pointer,
              Pointer<Pointer<COMObject>> ppIFrameEncode,
              Pointer<Pointer<COMObject>> ppIEncoderOptions,
            )
          >
        >
      >()
      .value
      .asFunction<
        int Function(
          Pointer,
          Pointer<Pointer<COMObject>> ppIFrameEncode,
          Pointer<Pointer<COMObject>> ppIEncoderOptions,
        )
      >()(ptr.ref.lpVtbl, ppIFrameEncode, ppIEncoderOptions);

  int Commit() => ptr.ref.vtable
      .elementAt(11)
      .cast<Pointer<NativeFunction<Int32 Function(Pointer)>>>()
      .value
      .asFunction<int Function(Pointer)>()(ptr.ref.lpVtbl);
}

// IWICBitmapFrameEncode
class IWICBitmapFrameEncode extends IUnknown {
  IWICBitmapFrameEncode(super.ptr);

  int Initialize(Pointer<COMObject> pIEncoderOptions) => ptr.ref.vtable
      .elementAt(3)
      .cast<
        Pointer<
          NativeFunction<
            Int32 Function(Pointer, Pointer<COMObject> pIEncoderOptions)
          >
        >
      >()
      .value
      .asFunction<
        int Function(Pointer, Pointer<COMObject> pIEncoderOptions)
      >()(ptr.ref.lpVtbl, pIEncoderOptions);

  int WriteSource(Pointer<COMObject> pIBitmapSource, Pointer<RECT> prc) => ptr
      .ref
      .vtable
      .elementAt(11)
      .cast<
        Pointer<
          NativeFunction<
            Int32 Function(
              Pointer,
              Pointer<COMObject> pIBitmapSource,
              Pointer<RECT> prc,
            )
          >
        >
      >()
      .value
      .asFunction<
        int Function(
          Pointer,
          Pointer<COMObject> pIBitmapSource,
          Pointer<RECT> prc,
        )
      >()(ptr.ref.lpVtbl, pIBitmapSource, prc);

  int Commit() => ptr.ref.vtable
      .elementAt(12)
      .cast<Pointer<NativeFunction<Int32 Function(Pointer)>>>()
      .value
      .asFunction<int Function(Pointer)>()(ptr.ref.lpVtbl);
}

// IPropertyBag2
class IPropertyBag2 extends IUnknown {
  IPropertyBag2(super.ptr);

  static const IID = IID_IPropertyBag2;

  int Write(
    int cProperties,
    Pointer<PROPBAG2> pPropBag,
    Pointer<VARIANT> pvarValue,
  ) => ptr.ref.vtable
      .elementAt(4)
      .cast<
        Pointer<
          NativeFunction<
            Int32 Function(
              Pointer,
              Uint32 cProperties,
              Pointer<PROPBAG2> pPropBag,
              Pointer<VARIANT> pvarValue,
            )
          >
        >
      >()
      .value
      .asFunction<
        int Function(
          Pointer,
          int cProperties,
          Pointer<PROPBAG2> pPropBag,
          Pointer<VARIANT> pvarValue,
        )
      >()(ptr.ref.lpVtbl, cProperties, pPropBag, pvarValue);
}
