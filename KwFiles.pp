unit KwFiles;

{$mode delphi}

interface

  uses
    KwParams;

  procedure SetFileTags(Parameters: TKwParams);

implementation

  uses
    Windows, ActiveX, ComObj, SysUtils, StrUtils, Variants, PropSys, PropStore;

  function GetKeywordsPropertyKey: PROPERTYKEY;
  begin
    GetPropertyKeyFromCanonicalName('System.Keywords', Result);
  end;

  function SplitTags(TagString: String): TStringArray;
  var
    Tags: TStringArray;
    i: Integer;
  begin
    Tags := SplitString(TagString, ',');
    SetLength(Result, Length(Tags));
    for i := 0 to Length(Tags) - 1 do begin
      Result[i] := Trim(Tags[i]);
    end;
  end;

  function SysAllocString(psz: PWideChar): PWideChar; stdcall; external 'oleaut32.dll';
  function CoTaskMemAlloc(cb: SIZE_T): Pointer; stdcall; external 'ole32.dll';

  function TagsToVariant(Tags: TStringArray): TPropVariant;
  var
    i: Integer;
    Vector: ^CALPWSTR;
    PStrArray: ^PWideChar;
    WStr: WideString;
  begin
    PropVariantInit(Result);

    if Length(Tags) = 0 then begin
      Exit;
    end;

    Result.vt := VT_VECTOR or VT_LPWSTR;
    Vector := @Result.parray;
    Vector^.cElems := Length(Tags);
    Vector^.pElems := CoTaskMemAlloc(Length(Tags) * SizeOf(PWideChar));
    
    PStrArray := Vector^.pElems;
    for i := 0 to Length(Tags) - 1 do begin
      WStr := WideString(Tags[i]);
      PStrArray^ := SysAllocString(PWideChar(WStr));
      Inc(PStrArray);
    end;
  end;

  const
    VT_VECTOR = $1000;
    VT_LPWSTR = $001F;

  type
    CALPWSTR = record
      cElems: ULONG;
      pElems: ^PWideChar;
    end;

  function VariantToTags(const PropVar: TPropVariant): TStringArray;
  var
    i: Integer;
    LBound, UBound: LongInt;
    Str: WideString;
    Index: LongInt;
    Vector: ^CALPWSTR;
    PStrArray: ^PWideChar;
  begin
    SetLength(Result, 0);

    if (PropVar.vt and VT_VECTOR) <> 0 then begin
      Vector := @PropVar.parray;
      SetLength(Result, Vector^.cElems);
      PStrArray := Vector^.pElems;
      for i := 0 to Vector^.cElems - 1 do begin
        Result[i] := WideString(PStrArray^);
        Inc(PStrArray);
      end;
      Exit;
    end;

    if (PropVar.vt and VT_ARRAY) = 0 then begin
      Exit;
    end;

    if SafeArrayGetDim(PropVar.parray) <> 1 then begin
      Exit;
    end;

    SafeArrayGetLBound(PropVar.parray, 1, LBound);
    SafeArrayGetUBound(PropVar.parray, 1, UBound);
    
    SetLength(Result, UBound - LBound + 1);

    for i := LBound to UBound do begin
      Index := i;
      SafeArrayGetElement(PropVar.parray, @Index, Str);
      Result[i - LBound] := Str;
    end;
  end;

  procedure SetFileTags;
  var
    Store: IPropertyStore;
    Key: PROPERTYKEY;
    PropVar: TPropVariant;
    FilePath: WideString;
    NewTags, ExistingTags, ResultTags: TStringArray;
    i, j: Integer;
    Found: Boolean;
    hr: HRESULT;
  begin

    CoInitialize(Nil);
    try

      if not FileExists(Parameters.FilePath) then begin
        WriteLn(StdErr, 'File not found: ', Parameters.FilePath);
        ExitCode := 1;
        Exit;
      end;

      FilePath := WideString(ExpandFileName(Parameters.FilePath));
      Key := GetKeywordsPropertyKey;

      hr := SHGetPropertyStoreFromParsingName(PWideChar(FilePath), Nil, GPS_READWRITE, IPropertyStore, Store);
      
      if not Succeeded(hr) then begin
        WriteLn(StdErr, 'File type does not support System.Keywords property');
        ExitCode := 1;
        Exit;
      end;

      PropVariantInit(PropVar);
      Store.GetValue(Key, PropVar);
      ExistingTags := VariantToTags(PropVar);
      PropVariantClear(PropVar);

      case Parameters.Operation of

        opSet:
          begin
            NewTags := SplitTags(Parameters.Tags);
            PropVar := TagsToVariant(NewTags);
            Store.SetValue(Key, PropVar);
          end;

        opAdd:
          begin
            NewTags := SplitTags(Parameters.Tags);
            SetLength(ResultTags, Length(ExistingTags));
            for i := 0 to Length(ExistingTags) - 1 do begin
              ResultTags[i] := ExistingTags[i];
            end;

            for i := 0 to Length(NewTags) - 1 do begin
              Found := False;
              for j := 0 to Length(ExistingTags) - 1 do begin
                if LowerCase(NewTags[i]) = LowerCase(ExistingTags[j]) then begin
                  Found := True;
                  Break;
                end;
              end;
              if not Found then begin
                SetLength(ResultTags, Length(ResultTags) + 1);
                ResultTags[High(ResultTags)] := NewTags[i];
              end;
            end;

            PropVar := TagsToVariant(ResultTags);
            Store.SetValue(Key, PropVar);
          end;

        opRemove:
          begin
            NewTags := SplitTags(Parameters.Tags);
            SetLength(ResultTags, 0);

            for i := 0 to Length(ExistingTags) - 1 do begin
              Found := False;
              for j := 0 to Length(NewTags) - 1 do begin
                if LowerCase(ExistingTags[i]) = LowerCase(NewTags[j]) then begin
                  Found := True;
                  Break;
                end;
              end;
              if not Found then begin
                SetLength(ResultTags, Length(ResultTags) + 1);
                ResultTags[High(ResultTags)] := ExistingTags[i];
              end;
            end;

            PropVar := TagsToVariant(ResultTags);
            Store.SetValue(Key, PropVar);
          end;

        opClear:
          begin
            PropVariantInit(PropVar);
            Store.SetValue(Key, PropVar);
          end;

      end;

      if not Succeeded(Store.Commit) then begin
        WriteLn(StdErr, 'Failed to commit keywords');
        ExitCode := 1;
      end;

    finally
      CoUninitialize;
    end;

  end;

end.
