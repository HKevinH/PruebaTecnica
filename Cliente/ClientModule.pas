unit ClientModule;

interface

uses
  System.SysUtils, System.Classes, System.JSON,
  System.Net.HttpClient, System.Net.URLClient,
  Data.DB,
  FireDAC.Comp.Client;

type
  TClientModule1 = class(TDataModule)
    procedure DataModuleCreate(Sender: TObject);
    procedure DataModuleDestroy(Sender: TObject);
  private
    FHttp: THTTPClient;
    FBaseUrl: string;
    qryCli: TFDMemTable;
    qryPro: TFDMemTable;
    qryCab: TFDMemTable;
    qryDet: TFDMemTable;
    FdsCli: TDataSource;
    FdsPro: TDataSource;
    FdsCab: TDataSource;
    FdsDet: TDataSource;

    function HttpGet(const ResourcePath: string): string;
    function HttpPost(const ResourcePath, JsonText: string): string;
    function CurrentUrl(const ResourcePath: string): string;
    procedure InitTableClientes;
    procedure InitTableProductos;
    procedure InitTableCabeza;
    procedure InitTableDetalle;
    procedure LoadClientesFromJson(const JsonText: string);
    procedure LoadProductosFromJson(const JsonText: string);
    procedure LoadCabezaFromJson(const JsonText: string);
    procedure LoadDetalleFromJson(const JsonText: string);
    function CurrentClienteJson: string;
    function CurrentProductoJson: string;
    function CurrentCabezaJson: string;
    function CurrentDetalleJson: string;
    class function JsonString(const Json: TJSONObject; const Name: string): string; static;
    class function JsonInteger(const Json: TJSONObject; const Name: string): Integer; static;
    class function JsonFloat(const Json: TJSONObject; const Name: string): Double; static;
  public
    function Conectar(const ServerUrl: string): string;
    procedure Desconectar;
    procedure RefreshClientes;
    procedure RefreshProductos;
    procedure RefreshCabeza;
    procedure RefreshDetalle;
    procedure SaveCliente;
    procedure SaveProducto;
    function SaveFactura: Integer;
    procedure SaveDetalle;
    procedure DeleteCliente;
    procedure DeleteProducto;
    procedure DeleteFactura;
    procedure DeleteDetalle;

    property dsCli: TDataSource read FdsCli;
    property dsPro: TDataSource read FdsPro;
    property dsCab: TDataSource read FdsCab;
    property dsDet: TDataSource read FdsDet;
    property Clientes: TFDMemTable read qryCli;
    property Productos: TFDMemTable read qryPro;
    property Cabeza: TFDMemTable read qryCab;
    property Detalle: TFDMemTable read qryDet;
    property ServerUrl: string read FBaseUrl;
  end;

var
  ClientModule1: TClientModule1;

implementation

{$R *.dfm}

function ResolveServerUrl: string;
begin
  Result := 'http://127.0.0.1:8080';
end;

class function TClientModule1.JsonString(const Json: TJSONObject; const Name: string): string;
var
  Value: TJSONValue;
begin
  Result := '';
  if Json = nil then
    Exit;
  Value := Json.Values[Name];
  if Assigned(Value) then
    Result := Value.Value;
end;

class function TClientModule1.JsonInteger(const Json: TJSONObject; const Name: string): Integer;
begin
  Result := StrToIntDef(JsonString(Json, Name), 0);
end;

class function TClientModule1.JsonFloat(const Json: TJSONObject; const Name: string): Double;
begin
  Result := StrToFloatDef(JsonString(Json, Name), 0, TFormatSettings.Invariant);
end;

procedure TClientModule1.InitTableClientes;
begin
  qryCli.FieldDefs.Clear;
  qryCli.FieldDefs.Add('CLIENTE', ftInteger);
  qryCli.FieldDefs.Add('NOMBRE_CLIENTE', ftString, 100);
  qryCli.FieldDefs.Add('TELEFONO', ftString, 30);
  qryCli.FieldDefs.Add('DIRECCION', ftString, 250);
  qryCli.CreateDataSet;
end;

procedure TClientModule1.InitTableProductos;
begin
  qryPro.FieldDefs.Clear;
  qryPro.FieldDefs.Add('PRODUCTO', ftInteger);
  qryPro.FieldDefs.Add('NOMBRE_PRODUCTO', ftString, 100);
  qryPro.FieldDefs.Add('VALOR', ftFloat);
  qryPro.CreateDataSet;
end;

procedure TClientModule1.InitTableCabeza;
begin
  qryCab.FieldDefs.Clear;
  qryCab.FieldDefs.Add('NUMERO', ftInteger);
  qryCab.FieldDefs.Add('FECHA', ftString, 10);
  qryCab.FieldDefs.Add('CLIENTE', ftInteger);
  qryCab.FieldDefs.Add('TOTAL', ftFloat);
  qryCab.CreateDataSet;
end;

procedure TClientModule1.InitTableDetalle;
begin
  qryDet.FieldDefs.Clear;
  qryDet.FieldDefs.Add('ID', ftInteger);
  qryDet.FieldDefs.Add('NUMERO', ftInteger);
  qryDet.FieldDefs.Add('PRODUCTO', ftInteger);
  qryDet.FieldDefs.Add('CANTIDAD', ftInteger);
  qryDet.FieldDefs.Add('VALOR', ftFloat);
  qryDet.CreateDataSet;
end;

function TClientModule1.CurrentUrl(const ResourcePath: string): string;
begin
  Result := FBaseUrl + ResourcePath;
end;

function TClientModule1.HttpGet(const ResourcePath: string): string;
var
  Response: IHTTPResponse;
begin
  Response := FHttp.Get(CurrentUrl(ResourcePath));
  Result := Response.ContentAsString(TEncoding.UTF8);
  if Response.StatusCode >= 400 then
    raise Exception.Create(Result);
end;

function TClientModule1.HttpPost(const ResourcePath, JsonText: string): string;
var
  RequestStream: TStringStream;
  Response: IHTTPResponse;
begin
  RequestStream := TStringStream.Create(JsonText, TEncoding.UTF8);
  try
    Response := FHttp.Post(CurrentUrl(ResourcePath), RequestStream);
    Result := Response.ContentAsString(TEncoding.UTF8);
    if Response.StatusCode >= 400 then
      raise Exception.Create(Result);
  finally
    RequestStream.Free;
  end;
end;

procedure TClientModule1.LoadClientesFromJson(const JsonText: string);
var
  Root: TJSONValue;
  Items: TJSONArray;
  Item: TJSONValue;
  Obj: TJSONObject;
begin
  Root := TJSONObject.ParseJSONValue(JsonText);
  try
    qryCli.DisableControls;
    qryCli.EmptyDataSet;
    if not (Root is TJSONArray) then
      Exit;
    Items := TJSONArray(Root);
    for Item in Items do
    begin
      Obj := Item as TJSONObject;
      qryCli.AppendRecord([
        JsonInteger(Obj, 'CLIENTE'),
        JsonString(Obj, 'NOMBRE_CLIENTE'),
        JsonString(Obj, 'TELEFONO'),
        JsonString(Obj, 'DIRECCION')
      ]);
    end;
    qryCli.First;
  finally
    qryCli.EnableControls;
    Root.Free;
  end;
end;

procedure TClientModule1.LoadProductosFromJson(const JsonText: string);
var
  Root: TJSONValue;
  Items: TJSONArray;
  Item: TJSONValue;
  Obj: TJSONObject;
begin
  Root := TJSONObject.ParseJSONValue(JsonText);
  try
    qryPro.DisableControls;
    qryPro.EmptyDataSet;
    if not (Root is TJSONArray) then
      Exit;
    Items := TJSONArray(Root);
    for Item in Items do
    begin
      Obj := Item as TJSONObject;
      qryPro.AppendRecord([
        JsonInteger(Obj, 'PRODUCTO'),
        JsonString(Obj, 'NOMBRE_PRODUCTO'),
        JsonFloat(Obj, 'VALOR')
      ]);
    end;
    qryPro.First;
  finally
    qryPro.EnableControls;
    Root.Free;
  end;
end;

procedure TClientModule1.LoadCabezaFromJson(const JsonText: string);
var
  Root: TJSONValue;
  Items: TJSONArray;
  Item: TJSONValue;
  Obj: TJSONObject;
begin
  Root := TJSONObject.ParseJSONValue(JsonText);
  try
    qryCab.DisableControls;
    qryCab.EmptyDataSet;
    if not (Root is TJSONArray) then
      Exit;
    Items := TJSONArray(Root);
    for Item in Items do
    begin
      Obj := Item as TJSONObject;
      qryCab.AppendRecord([
        JsonInteger(Obj, 'NUMERO'),
        JsonString(Obj, 'FECHA'),
        JsonInteger(Obj, 'CLIENTE'),
        JsonFloat(Obj, 'TOTAL')
      ]);
    end;
    qryCab.First;
  finally
    qryCab.EnableControls;
    Root.Free;
  end;
end;

procedure TClientModule1.LoadDetalleFromJson(const JsonText: string);
var
  Root: TJSONValue;
  Items: TJSONArray;
  Item: TJSONValue;
  Obj: TJSONObject;
begin
  Root := TJSONObject.ParseJSONValue(JsonText);
  try
    qryDet.DisableControls;
    qryDet.EmptyDataSet;
    if not (Root is TJSONArray) then
      Exit;
    Items := TJSONArray(Root);
    for Item in Items do
    begin
      Obj := Item as TJSONObject;
      qryDet.AppendRecord([
        JsonInteger(Obj, 'ID'),
        JsonInteger(Obj, 'NUMERO'),
        JsonInteger(Obj, 'PRODUCTO'),
        JsonInteger(Obj, 'CANTIDAD'),
        JsonFloat(Obj, 'VALOR')
      ]);
    end;
    qryDet.First;
  finally
    qryDet.EnableControls;
    Root.Free;
  end;
end;

function TClientModule1.CurrentClienteJson: string;
var
  Json: TJSONObject;
begin
  Json := TJSONObject.Create;
  try
    Json.AddPair('CLIENTE', TJSONNumber.Create(qryCli.FieldByName('CLIENTE').AsInteger));
    Json.AddPair('NOMBRE_CLIENTE', qryCli.FieldByName('NOMBRE_CLIENTE').AsString);
    Json.AddPair('TELEFONO', qryCli.FieldByName('TELEFONO').AsString);
    Json.AddPair('DIRECCION', qryCli.FieldByName('DIRECCION').AsString);
    Result := Json.ToJSON;
  finally
    Json.Free;
  end;
end;

function TClientModule1.CurrentProductoJson: string;
var
  Json: TJSONObject;
begin
  Json := TJSONObject.Create;
  try
    Json.AddPair('PRODUCTO', TJSONNumber.Create(qryPro.FieldByName('PRODUCTO').AsInteger));
    Json.AddPair('NOMBRE_PRODUCTO', qryPro.FieldByName('NOMBRE_PRODUCTO').AsString);
    Json.AddPair('VALOR', TJSONNumber.Create(qryPro.FieldByName('VALOR').AsFloat));
    Result := Json.ToJSON;
  finally
    Json.Free;
  end;
end;

function TClientModule1.CurrentCabezaJson: string;
var
  Json: TJSONObject;
begin
  Json := TJSONObject.Create;
  try
    Json.AddPair('NUMERO', TJSONNumber.Create(qryCab.FieldByName('NUMERO').AsInteger));
    Json.AddPair('FECHA', qryCab.FieldByName('FECHA').AsString);
    Json.AddPair('CLIENTE', TJSONNumber.Create(qryCab.FieldByName('CLIENTE').AsInteger));
    Json.AddPair('TOTAL', TJSONNumber.Create(qryCab.FieldByName('TOTAL').AsFloat));
    Result := Json.ToJSON;
  finally
    Json.Free;
  end;
end;

function TClientModule1.CurrentDetalleJson: string;
var
  Json: TJSONObject;
begin
  Json := TJSONObject.Create;
  try
    Json.AddPair('ID', TJSONNumber.Create(qryDet.FieldByName('ID').AsInteger));
    Json.AddPair('NUMERO', TJSONNumber.Create(qryDet.FieldByName('NUMERO').AsInteger));
    Json.AddPair('PRODUCTO', TJSONNumber.Create(qryDet.FieldByName('PRODUCTO').AsInteger));
    Json.AddPair('CANTIDAD', TJSONNumber.Create(qryDet.FieldByName('CANTIDAD').AsInteger));
    Json.AddPair('VALOR', TJSONNumber.Create(qryDet.FieldByName('VALOR').AsFloat));
    Result := Json.ToJSON;
  finally
    Json.Free;
  end;
end;

procedure TClientModule1.DataModuleCreate(Sender: TObject);
begin
  FHttp := THTTPClient.Create;
  FBaseUrl := ResolveServerUrl;

  qryCli := TFDMemTable.Create(Self);
  qryPro := TFDMemTable.Create(Self);
  qryCab := TFDMemTable.Create(Self);
  qryDet := TFDMemTable.Create(Self);

  InitTableClientes;
  InitTableProductos;
  InitTableCabeza;
  InitTableDetalle;

  qryCab.IndexFieldNames := 'NUMERO';
  FdsCli := TDataSource.Create(Self); FdsCli.DataSet := qryCli;
  FdsPro := TDataSource.Create(Self); FdsPro.DataSet := qryPro;
  FdsCab := TDataSource.Create(Self); FdsCab.DataSet := qryCab;
  FdsDet := TDataSource.Create(Self); FdsDet.DataSet := qryDet;
  FdsCli.AutoEdit := True;
  FdsPro.AutoEdit := True;
  FdsCab.AutoEdit := True;
  FdsDet.AutoEdit := True;

  qryDet.MasterSource := FdsCab;
  qryDet.MasterFields := 'NUMERO';
  qryDet.IndexFieldNames := 'NUMERO;ID';
end;

procedure TClientModule1.DataModuleDestroy(Sender: TObject);
begin
  Desconectar;
  FHttp.Free;
end;

function TClientModule1.Conectar(const ServerUrl: string): string;
begin
  Result := '';
  try
    if Trim(ServerUrl) <> '' then
      FBaseUrl := TrimRight(ServerUrl)
    else
      FBaseUrl := ResolveServerUrl;

    if (Pos('http://', LowerCase(FBaseUrl)) <> 1) and
       (Pos('https://', LowerCase(FBaseUrl)) <> 1) then
      FBaseUrl := 'http://' + FBaseUrl;

    HttpGet('/health');
    RefreshClientes;
    RefreshProductos;
    RefreshCabeza;
    RefreshDetalle;
  except
    on E: Exception do
      Result := E.Message;
  end;
end;

procedure TClientModule1.Desconectar;
begin
  qryCli.EmptyDataSet;
  qryPro.EmptyDataSet;
  qryCab.EmptyDataSet;
  qryDet.EmptyDataSet;
end;

procedure TClientModule1.RefreshClientes;
begin
  LoadClientesFromJson(HttpGet('/clientes'));
end;

procedure TClientModule1.RefreshProductos;
begin
  LoadProductosFromJson(HttpGet('/productos'));
end;

procedure TClientModule1.RefreshCabeza;
begin
  LoadCabezaFromJson(HttpGet('/facturas'));
end;

procedure TClientModule1.RefreshDetalle;
begin
  LoadDetalleFromJson(HttpGet('/detalles'));
end;

procedure TClientModule1.SaveCliente;
begin
  HttpPost('/cliente/save', CurrentClienteJson);
end;

procedure TClientModule1.SaveProducto;
begin
  HttpPost('/producto/save', CurrentProductoJson);
end;

function TClientModule1.SaveFactura: Integer;
var
  ResponseText: string;
  Json: TJSONValue;
begin
  ResponseText := HttpPost('/factura/save', CurrentCabezaJson);
  Result := 0;
  Json := TJSONObject.ParseJSONValue(ResponseText);
  try
    if Json is TJSONObject then
      Result := JsonInteger(TJSONObject(Json), 'NUMERO');
  finally
    Json.Free;
  end;
end;

procedure TClientModule1.SaveDetalle;
begin
  HttpPost('/detalle/save', CurrentDetalleJson);
end;

procedure TClientModule1.DeleteCliente;
begin
  HttpPost('/cliente/delete', CurrentClienteJson);
end;

procedure TClientModule1.DeleteProducto;
begin
  HttpPost('/producto/delete', CurrentProductoJson);
end;

procedure TClientModule1.DeleteFactura;
begin
  HttpPost('/factura/delete', CurrentCabezaJson);
end;

procedure TClientModule1.DeleteDetalle;
begin
  HttpPost('/detalle/delete', CurrentDetalleJson);
end;

end.
