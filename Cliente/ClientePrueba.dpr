program ClientePrueba;

uses
  Vcl.Forms,
  FireDAC.DApt,
  ClientBusiness in 'ClientBusiness.pas' {ClientBusiness1},
  ClientModule in 'ClientModule.pas' {ClientModule1},
  ClientForm in 'ClientForm.pas' {FormCliente};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TClientModule1, ClientModule1);
  ClientBusiness1 := TClientBusiness.Create(Application);
  Application.CreateForm(TFormCliente, FormCliente);
  Application.Run;
end.
