program BFA;

{$mode objfpc}{$H+}{$J-}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  Interfaces, // LCL widgetset
  Forms,
  uModelo,
  uCripto,
  uPersistencia,
  uAnalises,
  uGrafoCanvas,
  uExportacao,
  uAtualizacao,
  uPrincipal;

{$R *.res}

var
  FormPrincipal: TFormPrincipal;

begin
  RequireDerivedFormResource := False;
  Application.Scaled := True;
  Application.Title := 'BFA';
  Application.Initialize;
  Application.CreateForm(TFormPrincipal, FormPrincipal);
  Application.Run;
end.
