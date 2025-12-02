unit KwParams;

{$mode delphi}

interface

  uses
    SysUtils;

  type

    TTagOperation = (opSet, opAdd, opRemove, opClear);

    TKwParams = record
      Operation: TTagOperation;
      FilePath: String;
      Tags: String;
    end;

  function ParseCommandLineParameters: TKwParams;

implementation

  uses
    StrUtils;

  function ParseCommandLineParameters;
  var
    i: Integer;
    Param: String;
  begin

    Result.Operation := opSet;
    Result.FilePath := '';
    Result.Tags := '';

    if ParamCount = 0 then begin
      Exit;
    end;

    i := 1;

    while i <= ParamCount do begin

      Param := ParamStr(i);

      if Param = '-a' then begin
        Result.Operation := opAdd;
      end else if Param = '-r' then begin
        Result.Operation := opRemove;
      end else if Param = '-c' then begin
        Result.Operation := opClear;
      end else if Result.FilePath = '' then begin
        Result.FilePath := Param;
      end else begin
        if Result.Tags <> '' then begin
          Result.Tags := Result.Tags + ',';
        end;
        Result.Tags := Result.Tags + Param;
      end;

      Inc(i);

    end;

  end;

end.
