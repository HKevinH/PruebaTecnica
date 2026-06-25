unit ClientForm;

interface

uses
  Winapi.Windows, Winapi.Messages,
  System.SysUtils, System.Classes,
  System.UITypes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls,
  Vcl.Grids, Vcl.DBGrids, Vcl.DBCtrls, Vcl.Dialogs,
  Data.DB,
  ClientModule,
  ClientBusiness;

type
  TFormCliente = class(TForm)
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
  private
    { UI }
    FpnlSalary: TPanel;
    FeditSalaryName, FeditSalaryHours: TEdit;
    FbtnSalaryCalc: TButton;
    FlblSalaryResult: TLabel;
    FpnlConn: TPanel;
    FbtnConn: TButton;
    FlblConn: TLabel;
    FPage   : TPageControl;
    FTabSal, FTabCli, FTabPro, FTabFac: TTabSheet;

    FbtnNovoCli, FbtnSalvarCli, FbtnCancelarCli,
    FbtnDelCli,  FbtnRefCli: TButton;
    FpnlCliEdit: TPanel;
    FedtCliNombre, FedtCliTelefono: TDBEdit;
    FmemoCliDireccion: TDBMemo;
    FgridCli: TDBGrid;

    FbtnNovoPro, FbtnSalvarPro, FbtnCancelarPro,
    FbtnDelPro,  FbtnRefPro: TButton;
    FpnlProEdit: TPanel;
    FmemoProDescripcion: TDBMemo;
    FedtProPrecio: TDBEdit;
    FgridPro: TDBGrid;

    FbtnNovaFac, FbtnSalvarFac, FbtnCancelarFac,
    FbtnDelFac,  FbtnRefFac: TButton;
    FpnlFacEdit: TPanel;
    FlookFacCliente: TComboBox;
    FedtFacFecha, FedtFacTotal: TDBEdit;
    FgridFac, FgridDet: TDBGrid;
    FbtnNovoDet, FbtnSalvarDet, FbtnCancelarDet,
    FbtnDelDet,  FbtnRefDet: TButton;
    FpnlDetEdit: TPanel;
    FlookDetProducto: TComboBox;
    FedtDetCantidad, FedtDetPrecio: TDBEdit;

    function  MkBtn(P: TWinControl; X: Integer; const C: string;
                    E: TNotifyEvent): TButton;
    function  MkGrid(P: TWinControl; DS: TDataSource): TDBGrid;
    function  MkLabel(P: TWinControl; X, Y: Integer; const C: string): TLabel;
    function  MkDBEdit(P: TWinControl; X, Y, W: Integer; DS: TDataSource;
                       const FieldName: string): TDBEdit;
    function  MkDBMemo(P: TWinControl; X, Y, W, H: Integer; DS: TDataSource;
                       const FieldName: string): TDBMemo;
    function  MkCombo(P: TWinControl; X, Y, W: Integer; E: TNotifyEvent): TComboBox;
    procedure DataControlEnter(Sender: TObject);
    procedure CargarCombos;
    procedure FacClienteChange(Sender: TObject);
    procedure DetProductoChange(Sender: TObject);
    procedure CalcularSalarioClick(Sender: TObject);
    procedure BuildUI;

    procedure ConectarClick(Sender: TObject);

    procedure NuevoCliClick(Sender: TObject);    procedure SalvarCliClick(Sender: TObject);
    procedure CancelarCliClick(Sender: TObject); procedure DelCliClick(Sender: TObject);
    procedure RefCliClick(Sender: TObject);      procedure SyncCli;

    procedure NuevoProClick(Sender: TObject);    procedure SalvarProClick(Sender: TObject);
    procedure CancelarProClick(Sender: TObject); procedure DelProClick(Sender: TObject);
    procedure RefProClick(Sender: TObject);      procedure SyncPro;

    procedure NovaFacClick(Sender: TObject);     procedure SalvarFacClick(Sender: TObject);
    procedure CancelarFacClick(Sender: TObject); procedure DelFacClick(Sender: TObject);
    procedure RefFacClick(Sender: TObject);      procedure SyncFac;

    procedure NuevoDetClick(Sender: TObject);    procedure SalvarDetClick(Sender: TObject);
    procedure CancelarDetClick(Sender: TObject); procedure DelDetClick(Sender: TObject);
    procedure RefDetClick(Sender: TObject);      procedure SyncDet;
  end;

var
  FormCliente: TFormCliente;

implementation

{$R *.dfm}

procedure TFormCliente.FormCreate(Sender: TObject);
begin
  Font.Name := 'Segoe UI';
  Font.Size := 9;
  Width := 980; Height := 720;
  BuildUI;
end;

procedure TFormCliente.FormDestroy(Sender: TObject);
begin
  if Assigned(ClientModule1) then
    ClientModule1.Desconectar;
end;

{ ---- UI ---- }

function TFormCliente.MkBtn(P: TWinControl; X: Integer;
  const C: string; E: TNotifyEvent): TButton;
begin
  Result := TButton.Create(Self);
  Result.Parent := P; Result.Left := X; Result.Top := 7;
  Result.Width := 104; Result.Height := 28;
  Result.Caption := C; Result.OnClick := E;
  Result.Font.Name := 'Segoe UI';
  Result.Font.Size := 9;
end;

function TFormCliente.MkGrid(P: TWinControl; DS: TDataSource): TDBGrid;
begin
  Result := TDBGrid.Create(Self);
  Result.Parent := P; Result.Align := alClient;
  Result.DataSource := DS;
  Result.Options := Result.Options +
    [dgRowLines, dgColLines, dgRowSelect, dgEditing, dgAlwaysShowSelection];
  Result.Color := clWhite;
  Result.FixedColor := $00F2F2F2;
  Result.Font.Name := 'Segoe UI';
  Result.TitleFont.Name := 'Segoe UI';
end;

function TFormCliente.MkLabel(P: TWinControl; X, Y: Integer; const C: string): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := P;
  Result.Left := X;
  Result.Top := Y;
  Result.Caption := C;
  Result.Font.Name := 'Segoe UI';
  Result.Font.Size := 9;
end;

function TFormCliente.MkDBEdit(P: TWinControl; X, Y, W: Integer; DS: TDataSource;
  const FieldName: string): TDBEdit;
begin
  Result := TDBEdit.Create(Self);
  Result.Parent := P;
  Result.Left := X;
  Result.Top := Y;
  Result.Width := W;
  Result.DataSource := DS;
  Result.DataField := FieldName;
  Result.OnEnter := DataControlEnter;
end;

function TFormCliente.MkDBMemo(P: TWinControl; X, Y, W, H: Integer; DS: TDataSource;
  const FieldName: string): TDBMemo;
begin
  Result := TDBMemo.Create(Self);
  Result.Parent := P;
  Result.Left := X;
  Result.Top := Y;
  Result.Width := W;
  Result.Height := H;
  Result.DataSource := DS;
  Result.DataField := FieldName;
  Result.ScrollBars := ssVertical;
  Result.WordWrap := False;
  Result.WantReturns := False;
  Result.OnEnter := DataControlEnter;
end;

function TFormCliente.MkCombo(P: TWinControl; X, Y, W: Integer; E: TNotifyEvent): TComboBox;
begin
  Result := TComboBox.Create(Self);
  Result.Parent := P;
  Result.Left := X;
  Result.Top := Y;
  Result.Width := W;
  Result.Style := csDropDownList;
  Result.OnEnter := DataControlEnter;
  Result.OnChange := E;
end;

procedure TFormCliente.DataControlEnter(Sender: TObject);
var
  DataSet: TDataSet;
begin
  DataSet := nil;

  if Sender is TDBEdit then
    DataSet := TDBEdit(Sender).DataSource.DataSet
  else if Sender is TDBMemo then
    DataSet := TDBMemo(Sender).DataSource.DataSet
  else if Sender is TComboBox then
  begin
    if Sender = FlookFacCliente then
      DataSet := ClientModule1.Cabeza
    else if Sender = FlookDetProducto then
      DataSet := ClientModule1.Detalle;
  end;

  if Assigned(DataSet) and DataSet.Active and (not (DataSet.State in [dsInsert, dsEdit])) then
    DataSet.Edit;
end;

procedure TFormCliente.CargarCombos;
var
  IdValue: NativeInt;
  ItemIndex: Integer;
  CurrentClientId: Integer;
  CurrentProductId: Integer;
begin
  CurrentClientId := -1;
  if ClientModule1.Cabeza.Active and (not ClientModule1.Cabeza.IsEmpty) then
    CurrentClientId := ClientModule1.Cabeza.FieldByName('CLIENTE').AsInteger;

  FlookFacCliente.Items.BeginUpdate;
  try
    FlookFacCliente.Items.Clear;
    ClientModule1.Clientes.DisableControls;
    try
      ClientModule1.Clientes.First;
      while not ClientModule1.Clientes.Eof do
      begin
        IdValue := ClientModule1.Clientes.FieldByName('CLIENTE').AsInteger;
        FlookFacCliente.Items.AddObject(
          ClientModule1.Clientes.FieldByName('NOMBRE_CLIENTE').AsString,
          TObject(IdValue));
        ClientModule1.Clientes.Next;
      end;
    finally
      ClientModule1.Clientes.EnableControls;
    end;
  finally
    FlookFacCliente.Items.EndUpdate;
  end;
  FlookFacCliente.ItemIndex := -1;
  if CurrentClientId <> -1 then
    for ItemIndex := 0 to FlookFacCliente.Items.Count - 1 do
      if NativeInt(FlookFacCliente.Items.Objects[ItemIndex]) = CurrentClientId then
      begin
        FlookFacCliente.ItemIndex := ItemIndex;
        Break;
      end;

  CurrentProductId := -1;
  if ClientModule1.Detalle.Active and (not ClientModule1.Detalle.IsEmpty) then
    CurrentProductId := ClientModule1.Detalle.FieldByName('PRODUCTO').AsInteger;

  FlookDetProducto.Items.BeginUpdate;
  try
    FlookDetProducto.Items.Clear;
    ClientModule1.Productos.DisableControls;
    try
      ClientModule1.Productos.First;
      while not ClientModule1.Productos.Eof do
      begin
        IdValue := ClientModule1.Productos.FieldByName('PRODUCTO').AsInteger;
        FlookDetProducto.Items.AddObject(
          ClientModule1.Productos.FieldByName('NOMBRE_PRODUCTO').AsString + ' - $' +
          FormatFloat('#,##0.##', ClientModule1.Productos.FieldByName('VALOR').AsFloat),
          TObject(IdValue));
        ClientModule1.Productos.Next;
      end;
    finally
      ClientModule1.Productos.EnableControls;
    end;
  finally
    FlookDetProducto.Items.EndUpdate;
  end;
  FlookDetProducto.ItemIndex := -1;
  if CurrentProductId <> -1 then
    for ItemIndex := 0 to FlookDetProducto.Items.Count - 1 do
      if NativeInt(FlookDetProducto.Items.Objects[ItemIndex]) = CurrentProductId then
      begin
        FlookDetProducto.ItemIndex := ItemIndex;
        Break;
      end;
end;

procedure TFormCliente.FacClienteChange(Sender: TObject);
var
  SelectedIndex: Integer;
begin
  if not (ClientModule1.Cabeza.State in [dsInsert, dsEdit]) then
    Exit;
  SelectedIndex := FlookFacCliente.ItemIndex;
  if SelectedIndex >= 0 then
    ClientModule1.Cabeza.FieldByName('CLIENTE').AsInteger :=
      NativeInt(FlookFacCliente.Items.Objects[SelectedIndex]);
end;

procedure TFormCliente.DetProductoChange(Sender: TObject);
var
  SelectedIndex: Integer;
begin
  if not (ClientModule1.Detalle.State in [dsInsert, dsEdit]) then
    Exit;
  SelectedIndex := FlookDetProducto.ItemIndex;
  if SelectedIndex >= 0 then
    ClientModule1.Detalle.FieldByName('PRODUCTO').AsInteger :=
      NativeInt(FlookDetProducto.Items.Objects[SelectedIndex]);
end;

procedure TFormCliente.CalcularSalarioClick(Sender: TObject);
var
  Nombre: string;
  Horas: Integer;
begin
  Nombre := Trim(FeditSalaryName.Text);
  if Nombre = '' then
  begin
    ShowMessage('Ingresa el nombre del empleado.');
    Exit;
  end;

  if not TryStrToInt(Trim(FeditSalaryHours.Text), Horas) then
  begin
    ShowMessage('Ingresa un numero valido de horas.');
    Exit;
  end;

  if Horas < 0 then
  begin
    ShowMessage('Las horas no pueden ser negativas.');
    Exit;
  end;

  FlblSalaryResult.Caption := ClientBusiness1.CalcularSalario(Nombre, Horas);

  ShowMessage(FlblSalaryResult.Caption);
end;

procedure TFormCliente.BuildUI;

  function BtnBar(Tab: TTabSheet): TPanel;
  begin
    Result := TPanel.Create(Self);
    Result.Parent := Tab; Result.Align := alTop;
    Result.Height := 46; Result.BevelOuter := bvNone;
    Result.Color := $00F3F3F3;
    Result.ParentBackground := False;
  end;

var pnl: TPanel; Spl: TSplitter; Card: TPanel;
begin
  FpnlConn := TPanel.Create(Self);
  FpnlConn.Parent := Self; FpnlConn.Align := alTop;
  FpnlConn.Height := 40; FpnlConn.BevelOuter := bvNone;
  FpnlConn.Color := $00F3F3F3; FpnlConn.ParentBackground := False;

  FbtnConn := TButton.Create(Self);
  FbtnConn.Parent := FpnlConn; FbtnConn.Left := 8; FbtnConn.Top := 6;
  FbtnConn.Width := 140; FbtnConn.Height := 28;
  FbtnConn.Caption := 'Conectar BD';
  FbtnConn.OnClick := ConectarClick;
  FbtnConn.Font.Name := 'Segoe UI';
  FbtnConn.Font.Size := 9;

  FlblConn := TLabel.Create(Self);
  FlblConn.Parent := FpnlConn; FlblConn.Left := 158; FlblConn.Top := 12;
  FlblConn.Font.Style := [fsBold]; FlblConn.Font.Color := clGray;
  FlblConn.Caption := 'Sin conexi'#243'n  |  Ejecute primero ServidorPrueba.exe';
  FlblConn.Font.Name := 'Segoe UI';

  FPage := TPageControl.Create(Self);
  FPage.Parent := Self; FPage.Align := alClient;
  FPage.Font.Name := 'Segoe UI';
  FTabSal := TTabSheet.Create(FPage); FTabSal.PageControl := FPage; FTabSal.Caption := 'Salario';
  FTabCli := TTabSheet.Create(FPage); FTabCli.PageControl := FPage; FTabCli.Caption := 'Clientes';
  FTabPro := TTabSheet.Create(FPage); FTabPro.PageControl := FPage; FTabPro.Caption := 'Productos';
  FTabFac := TTabSheet.Create(FPage); FTabFac.PageControl := FPage; FTabFac.Caption := 'Facturas';

  FPage.ActivePage := FTabSal;

  FpnlSalary := TPanel.Create(Self);
  FpnlSalary.Parent := FTabSal;
  FpnlSalary.Align := alClient;
  FpnlSalary.BevelOuter := bvNone;
  FpnlSalary.Color := $00F7F7F7;
  FpnlSalary.ParentBackground := False;

  Card := TPanel.Create(Self);
  Card.Parent := FpnlSalary;
  Card.Align := alTop;
  Card.Height := 200;
  Card.AlignWithMargins := True;
  Card.Margins.SetBounds(24, 24, 24, 0);
  Card.BevelOuter := bvNone;
  Card.BevelInner := bvLowered;
  Card.BorderWidth := 1;
  Card.ParentBackground := False;
  Card.Color := clWhite;

  MkLabel(Card, 20, 18, 'C'#225'lculo de Salario Semanal');
  with MkLabel(Card, 20, 42, 'Ingresa el nombre del empleado y la cantidad de horas. Las primeras 48 horas se pagan a $25.000 y las extra a $35.000.') do
    Font.Color := clGray;

  MkLabel(Card, 20, 80, 'Empleado');
  MkLabel(Card, 262, 80, 'Horas');

  FeditSalaryName := TEdit.Create(Self);
  FeditSalaryName.Parent := Card;
  FeditSalaryName.Left := 20;
  FeditSalaryName.Top := 104;
  FeditSalaryName.Width := 220;
  FeditSalaryName.Font.Size := 10;

  FeditSalaryHours := TEdit.Create(Self);
  FeditSalaryHours.Parent := Card;
  FeditSalaryHours.Left := 262;
  FeditSalaryHours.Top := 104;
  FeditSalaryHours.Width := 90;
  FeditSalaryHours.Font.Size := 10;

  FbtnSalaryCalc := TButton.Create(Self);
  FbtnSalaryCalc.Parent := Card;
  FbtnSalaryCalc.Left := 378;
  FbtnSalaryCalc.Top := 102;
  FbtnSalaryCalc.Width := 150;
  FbtnSalaryCalc.Height := 32;
  FbtnSalaryCalc.Caption := 'Calcular salario';
  FbtnSalaryCalc.OnClick := CalcularSalarioClick;

  FlblSalaryResult := TLabel.Create(Self);
  FlblSalaryResult.Parent := Card;
  FlblSalaryResult.Left := 20;
  FlblSalaryResult.Top := 150;
  FlblSalaryResult.Width := 590;
  FlblSalaryResult.Caption := 'Resultado:';
  FlblSalaryResult.Font.Style := [fsBold];
  FlblSalaryResult.Font.Size := 10;
  FlblSalaryResult.Font.Color := clGreen;
  FlblSalaryResult.WordWrap := True;

  { Clientes }
  pnl := BtnBar(FTabCli);
  FbtnNovoCli    := MkBtn(pnl,   6, 'Nuevo',      NuevoCliClick);
  FbtnSalvarCli  := MkBtn(pnl, 116, 'Guardar',    SalvarCliClick);
  FbtnCancelarCli:= MkBtn(pnl, 226, 'Cancelar',   CancelarCliClick);
  FbtnDelCli     := MkBtn(pnl, 336, 'Eliminar',   DelCliClick);
  FbtnRefCli     := MkBtn(pnl, 446, 'Actualizar', RefCliClick);
  FbtnNovoCli.Enabled := False;
  FbtnDelCli.Enabled := False;
  FbtnRefCli.Enabled := False;
  FbtnSalvarCli.Enabled := False; FbtnCancelarCli.Enabled := False;
  FpnlCliEdit := TPanel.Create(Self);
  FpnlCliEdit.Parent := FTabCli;
  FpnlCliEdit.Align := alTop;
  FpnlCliEdit.Height := 92;
  FpnlCliEdit.BevelOuter := bvNone;
  FpnlCliEdit.Color := $00FCFCFC;
  FpnlCliEdit.ParentBackground := False;
  MkLabel(FpnlCliEdit, 12, 12, 'Nombre');
  MkLabel(FpnlCliEdit, 210, 12, 'Tel'#233'fono');
  MkLabel(FpnlCliEdit, 408, 12, 'Direcci'#243'n');
  FedtCliNombre := MkDBEdit(FpnlCliEdit, 12, 32, 180, ClientModule1.dsCli, 'NOMBRE_CLIENTE');
  FedtCliTelefono := MkDBEdit(FpnlCliEdit, 210, 32, 180, ClientModule1.dsCli, 'TELEFONO');
  FmemoCliDireccion := MkDBMemo(FpnlCliEdit, 408, 28, 280, 42, ClientModule1.dsCli, 'DIRECCION');
  FgridCli := MkGrid(FTabCli, ClientModule1.dsCli);

  { Productos }
  pnl := BtnBar(FTabPro);
  FbtnNovoPro    := MkBtn(pnl,   6, 'Nuevo',      NuevoProClick);
  FbtnSalvarPro  := MkBtn(pnl, 116, 'Guardar',    SalvarProClick);
  FbtnCancelarPro:= MkBtn(pnl, 226, 'Cancelar',   CancelarProClick);
  FbtnDelPro     := MkBtn(pnl, 336, 'Eliminar',   DelProClick);
  FbtnRefPro     := MkBtn(pnl, 446, 'Actualizar', RefProClick);
  FbtnNovoPro.Enabled := False;
  FbtnDelPro.Enabled := False;
  FbtnRefPro.Enabled := False;
  FbtnSalvarPro.Enabled := False; FbtnCancelarPro.Enabled := False;
  FpnlProEdit := TPanel.Create(Self);
  FpnlProEdit.Parent := FTabPro;
  FpnlProEdit.Align := alTop;
  FpnlProEdit.Height := 80;
  FpnlProEdit.BevelOuter := bvNone;
  FpnlProEdit.Color := $00FCFCFC;
  FpnlProEdit.ParentBackground := False;
  MkLabel(FpnlProEdit, 12, 12, 'Descripci'#243'n');
  MkLabel(FpnlProEdit, 408, 12, 'Precio');
  FmemoProDescripcion := MkDBMemo(FpnlProEdit, 12, 28, 360, 42, ClientModule1.dsPro, 'NOMBRE_PRODUCTO');
  FedtProPrecio := MkDBEdit(FpnlProEdit, 408, 32, 140, ClientModule1.dsPro, 'VALOR');
  FgridPro := MkGrid(FTabPro, ClientModule1.dsPro);

  { Facturas }
  pnl := BtnBar(FTabFac);
  FbtnNovaFac    := MkBtn(pnl,   6, 'Nueva',      NovaFacClick);
  FbtnSalvarFac  := MkBtn(pnl, 116, 'Guardar',    SalvarFacClick);
  FbtnCancelarFac:= MkBtn(pnl, 226, 'Cancelar',   CancelarFacClick);
  FbtnDelFac     := MkBtn(pnl, 336, 'Eliminar',   DelFacClick);
  FbtnRefFac     := MkBtn(pnl, 446, 'Actualizar', RefFacClick);
  FbtnNovaFac.Enabled := False;
  FbtnDelFac.Enabled := False;
  FbtnRefFac.Enabled := False;
  FbtnSalvarFac.Enabled := False; FbtnCancelarFac.Enabled := False;

  FpnlFacEdit := TPanel.Create(Self);
  FpnlFacEdit.Parent := FTabFac;
  FpnlFacEdit.Align := alTop;
  FpnlFacEdit.Height := 76;
  FpnlFacEdit.BevelOuter := bvNone;
  FpnlFacEdit.Color := $00FCFCFC;
  FpnlFacEdit.ParentBackground := False;
  MkLabel(FpnlFacEdit, 12, 12, 'Cliente');
  MkLabel(FpnlFacEdit, 360, 12, 'Fecha');
  MkLabel(FpnlFacEdit, 500, 12, 'Total');
  FlookFacCliente := MkCombo(FpnlFacEdit, 12, 32, 320, FacClienteChange);
  FedtFacFecha := MkDBEdit(FpnlFacEdit, 360, 32, 120, ClientModule1.dsCab, 'FECHA');
  FedtFacTotal := MkDBEdit(FpnlFacEdit, 500, 32, 120, ClientModule1.dsCab, 'TOTAL');
  FedtFacFecha.ReadOnly := True;
  FedtFacTotal.ReadOnly := True;

  FgridFac := TDBGrid.Create(Self);
  FgridFac.Parent := FTabFac; FgridFac.Align := alTop; FgridFac.Height := 200;
  FgridFac.DataSource := ClientModule1.dsCab;
  FgridFac.Options := FgridFac.Options + [dgRowLines, dgColLines, dgRowSelect, dgEditing];

  pnl := TPanel.Create(Self);
  pnl.Parent := FTabFac;
  pnl.Align := alTop;
  pnl.Height := 42;
  pnl.BevelOuter := bvNone;
  FbtnNovoDet    := MkBtn(pnl,   6, 'Nuevo Det',   NuevoDetClick);
  FbtnSalvarDet  := MkBtn(pnl, 116, 'Guardar Det', SalvarDetClick);
  FbtnCancelarDet:= MkBtn(pnl, 226, 'Cancelar Det',CancelarDetClick);
  FbtnDelDet     := MkBtn(pnl, 336, 'Eliminar Det',DelDetClick);
  FbtnRefDet     := MkBtn(pnl, 446, 'Actualizar Det', RefDetClick);
  FbtnNovoDet.Enabled := False;
  FbtnDelDet.Enabled := False;
  FbtnRefDet.Enabled := False;
  FbtnSalvarDet.Enabled := False; FbtnCancelarDet.Enabled := False;

  Spl := TSplitter.Create(Self);
  Spl.Parent := FTabFac; Spl.Align := alTop; Spl.Height := 4;

  FpnlDetEdit := TPanel.Create(Self);
  FpnlDetEdit.Parent := FTabFac;
  FpnlDetEdit.Align := alTop;
  FpnlDetEdit.Height := 78;
  FpnlDetEdit.BevelOuter := bvNone;
  FpnlDetEdit.Color := $00FCFCFC;
  FpnlDetEdit.ParentBackground := False;
  MkLabel(FpnlDetEdit, 12, 12, 'Producto');
  MkLabel(FpnlDetEdit, 340, 12, 'Cantidad');
  MkLabel(FpnlDetEdit, 450, 12, 'Precio');
  FlookDetProducto := MkCombo(FpnlDetEdit, 12, 32, 300, DetProductoChange);
  FedtDetCantidad := MkDBEdit(FpnlDetEdit, 340, 32, 90, ClientModule1.dsDet, 'CANTIDAD');
  FedtDetPrecio := MkDBEdit(FpnlDetEdit, 450, 32, 120, ClientModule1.dsDet, 'VALOR');

  FgridDet := TDBGrid.Create(Self);
  FgridDet.Parent := FTabFac; FgridDet.Align := alClient;
  FgridDet.DataSource := ClientModule1.dsDet;
  FgridDet.Options := FgridDet.Options + [dgRowLines, dgColLines, dgRowSelect, dgEditing];
end;

{ ---- Conexion ---- }

procedure TFormCliente.ConectarClick(Sender: TObject);
var
  ErrorText: string;
begin
  FbtnConn.Enabled := False;
  FlblConn.Caption := 'Conectando...'; FlblConn.Font.Color := clBlue;
  Application.ProcessMessages;

  try
    ErrorText := ClientBusiness1.Conectar('');
    if ErrorText <> '' then
      raise Exception.Create(ErrorText);

    FlblConn.Caption    := 'Conectado al servidor remoto';
    FlblConn.Font.Color := clGreen;
    CargarCombos;
    SyncCli;
    SyncPro;
    SyncFac;
    SyncDet;
  except
    on E: Exception do
    begin
      FlblConn.Caption    := 'Error de conexi'#243'n';
      FlblConn.Font.Color := clRed;
      ShowMessage('No se pudo conectar al servidor:' + sLineBreak + E.Message);
      FbtnConn.Enabled := True;
    end;
  end;
end;

{ ---- CLIENTES ---- }

procedure TFormCliente.NuevoCliClick(Sender: TObject);
begin
  ClientBusiness1.NuevoCliente;
  SyncCli;
  FedtCliNombre.SetFocus;
end;

procedure TFormCliente.SalvarCliClick(Sender: TObject);
begin
  try
    ClientBusiness1.GuardarCliente;
  except
    on E: Exception do
      ShowMessage(E.Message);
  end;
  SyncCli;
end;

procedure TFormCliente.CancelarCliClick(Sender: TObject);
begin
  ClientBusiness1.CancelarCliente;
  SyncCli;
end;

procedure TFormCliente.DelCliClick(Sender: TObject);
begin
  if ClientModule1.Clientes.IsEmpty then Exit;
  if MessageDlg('Eliminar cliente?', mtConfirmation, [mbYes,mbNo], 0) = mrYes then
  try
    ClientBusiness1.EliminarCliente;
    SyncCli;
  except
    on E: Exception do
      ShowMessage(E.Message);
  end;
end;

procedure TFormCliente.RefCliClick(Sender: TObject);
begin
  ClientModule1.RefreshClientes;
  CargarCombos;
  SyncCli;
end;

procedure TFormCliente.SyncCli;
var E: Boolean;
begin
  E := ClientModule1.Clientes.State in [dsInsert, dsEdit];
  FbtnNovoCli.Enabled := not E; FbtnDelCli.Enabled := not E; FbtnRefCli.Enabled := not E;
  FbtnSalvarCli.Enabled := E;   FbtnCancelarCli.Enabled := E;
end;

{ ---- PRODUCTOS ---- }

procedure TFormCliente.NuevoProClick(Sender: TObject);
begin
  ClientBusiness1.NuevoProducto;
  SyncPro;
  FmemoProDescripcion.SetFocus;
end;

procedure TFormCliente.SalvarProClick(Sender: TObject);
begin
  try
    ClientBusiness1.GuardarProducto;
  except
    on E: Exception do
      ShowMessage(E.Message);
  end;
  SyncPro;
end;

procedure TFormCliente.CancelarProClick(Sender: TObject);
begin
  ClientBusiness1.CancelarProducto;
  SyncPro;
end;

procedure TFormCliente.DelProClick(Sender: TObject);
begin
  if ClientModule1.Productos.IsEmpty then Exit;
  if MessageDlg('Eliminar producto?', mtConfirmation, [mbYes,mbNo], 0) = mrYes then
  try
    ClientBusiness1.EliminarProducto;
    SyncPro;
  except
    on E: Exception do
      ShowMessage(E.Message);
  end;
end;

procedure TFormCliente.RefProClick(Sender: TObject);
begin
  ClientModule1.RefreshProductos;
  CargarCombos;
  SyncPro;
end;

procedure TFormCliente.SyncPro;
var E: Boolean;
begin
  E := ClientModule1.Productos.State in [dsInsert, dsEdit];
  FbtnNovoPro.Enabled := not E; FbtnDelPro.Enabled := not E; FbtnRefPro.Enabled := not E;
  FbtnSalvarPro.Enabled := E;   FbtnCancelarPro.Enabled := E;
end;

{ ---- FACTURAS ---- }

procedure TFormCliente.NovaFacClick(Sender: TObject);
begin
  ClientBusiness1.NuevaFactura;
  SyncFac;
  FlookFacCliente.SetFocus;
end;

procedure TFormCliente.SalvarFacClick(Sender: TObject);
begin
  try
    ClientBusiness1.GuardarFactura;
  except
    on E: Exception do
      ShowMessage(E.Message);
  end;
  SyncFac;
end;

procedure TFormCliente.CancelarFacClick(Sender: TObject);
begin
  ClientBusiness1.CancelarFactura;
  SyncFac;
end;

procedure TFormCliente.DelFacClick(Sender: TObject);
begin
  if ClientModule1.Cabeza.IsEmpty then Exit;
  if MessageDlg('Eliminar factura?', mtConfirmation, [mbYes,mbNo], 0) = mrYes then
  try
    ClientBusiness1.EliminarFactura;
    SyncFac;
  except
    on E: Exception do
      ShowMessage(E.Message);
  end;
end;

procedure TFormCliente.RefFacClick(Sender: TObject);
begin
  ClientModule1.RefreshCabeza;
  ClientModule1.RefreshDetalle;
  CargarCombos;
  SyncFac;
end;

procedure TFormCliente.SyncFac;
var E: Boolean;
begin
  E := ClientModule1.Cabeza.State in [dsInsert, dsEdit];
  FbtnNovaFac.Enabled := not E; FbtnDelFac.Enabled := not E; FbtnRefFac.Enabled := not E;
  FbtnSalvarFac.Enabled := E;   FbtnCancelarFac.Enabled := E;
end;

{ ---- DETALLE ---- }

procedure TFormCliente.NuevoDetClick(Sender: TObject);
begin
  ClientBusiness1.NuevoDetalle;
  SyncDet;
  FlookDetProducto.SetFocus;
end;

procedure TFormCliente.SalvarDetClick(Sender: TObject);
begin
  try
    ClientBusiness1.GuardarDetalle;
  except
    on E: Exception do
      ShowMessage(E.Message);
  end;
  SyncDet;
end;

procedure TFormCliente.CancelarDetClick(Sender: TObject);
begin
  ClientBusiness1.CancelarDetalle;
  SyncDet;
end;

procedure TFormCliente.DelDetClick(Sender: TObject);
begin
  if ClientModule1.Detalle.IsEmpty then Exit;
  if MessageDlg('Eliminar detalle?', mtConfirmation, [mbYes,mbNo], 0) = mrYes then
  try
    ClientBusiness1.EliminarDetalle;
    SyncDet;
  except
    on E: Exception do
      ShowMessage(E.Message);
  end;
end;

procedure TFormCliente.RefDetClick(Sender: TObject);
begin
  ClientModule1.RefreshDetalle;
  CargarCombos;
  SyncDet;
end;

procedure TFormCliente.SyncDet;
var E: Boolean;
begin
  E := ClientModule1.Detalle.State in [dsInsert, dsEdit];
  FbtnNovoDet.Enabled := not E;
  FbtnDelDet.Enabled := not E;
  FbtnRefDet.Enabled := not E;
  FbtnSalvarDet.Enabled := E;
  FbtnCancelarDet.Enabled := E;
end;

end.
