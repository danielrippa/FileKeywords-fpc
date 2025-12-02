unit PropStore;

{$mode delphi}

interface

  uses
    Windows, ActiveX, PropSys;

  function SHGetPropertyStoreFromParsingName(pszPath: PWideChar; pbc: Pointer; grfMode: DWORD; const riid: TGUID; out ppv): HRESULT; stdcall; external 'shell32.dll';
  function PropVariantClear(var pv: TPropVariant): HRESULT; stdcall; external 'ole32.dll';
  
  procedure PropVariantInit(var pv: TPropVariant);

  const
    GPS_READWRITE = $00000002;

  type

    IPropertyStore = interface(IUnknown)
      ['{886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99}']
      function GetCount(out cProps: DWORD): HRESULT; stdcall;
      function GetAt(iProp: DWORD; out pkey: PROPERTYKEY): HRESULT; stdcall;
      function GetValue(const key: PROPERTYKEY; out pv: TPropVariant): HRESULT; stdcall;
      function SetValue(const key: PROPERTYKEY; const propvar: TPropVariant): HRESULT; stdcall;
      function Commit: HRESULT; stdcall;
    end;

implementation

  procedure PropVariantInit(var pv: TPropVariant);
  begin
    FillChar(pv, SizeOf(TPropVariant), 0);
  end;

end.
