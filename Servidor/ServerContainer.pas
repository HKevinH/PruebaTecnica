unit ServerContainer;

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, System.JSON,
  Data.DB,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls,
  IdContext, IdCustomHTTPServer, IdHTTPServer,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param,
  FireDAC.Stan.Error, FireDAC.UI.Intf, FireDAC.Phys.Intf,
  FireDAC.Stan.Async, FireDAC.Stan.Def, FireDAC.Stan.Pool,
  FireDAC.Phys, FireDAC.Phys.SQLite, FireDAC.Phys.SQLiteDef,
  FireDAC.Stan.ExprFuncs, FireDAC.Phys.SQLiteWrapper.Stat,
  FireDAC.VCLUI.Wait, FireDAC.Comp.Client;

type
  TForm2 = class(TForm)
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
  private
    FpnlStatus: TPanel;
    FlblStatus: TLabel;
    FlblDB: TLabel;
    FbtnIniciar: TButton;
    FbtnDetener: TButton;
    FConn: TFDConnection;
    FDriver: TFDPhysSQLiteDriverLink;
    FDBPath: string;
    FServer: TIdHTTPServer;

    procedure BtnIniciarClick(Sender: TObject);
    procedure BtnDetenerClick(Sender: TObject);
    procedure IniciarDB;
    procedure StartServer;
    procedure StopServer;
    procedure ServerCommandGet(AContext: TIdContext; ARequestInfo: TIdHTTPRequestInfo; AResponseInfo: TIdHTTPResponseInfo);
    procedure ServerCommandOther(AContext: TIdContext; ARequestInfo: TIdHTTPRequestInfo; AResponseInfo: TIdHTTPResponseInfo);
    function SchemaMatchesExpected: Boolean;
    procedure RecreateSchema;
    function QueryToJson(const SQLText: string; const Fields: array of string): string;
    function CountRows(const SQLText: string; const IdValue: Integer): Integer;
    function SaveCliente(const Body: TJSONObject): Integer;
    function SaveProducto(const Body: TJSONObject): Integer;
    function SaveFactura(const Body: TJSONObject): Integer;
    function SaveDetalle(const Body: TJSONObject): Integer;
    procedure DeleteCliente(const Body: TJSONObject);
    procedure DeleteProducto(const Body: TJSONObject);
    procedure DeleteFactura(const Body: TJSONObject);
    procedure DeleteDetalle(const Body: TJSONObject);
    class function JString(const Obj: TJSONObject; const Name: string): string; static;
    class function JInteger(const Obj: TJSONObject; const Name: string): Integer; static;
    class function JFloat(const Obj: TJSONObject; const Name: string): Double; static;
    function ReadBody(ARequestInfo: TIdHTTPRequestInfo): string;
    procedure SendText(AResponseInfo: TIdHTTPResponseInfo; const Text: string; const ContentType: string = 'application/json; charset=utf-8'; StatusCode: Integer = 200);
    procedure SendError(AResponseInfo: TIdHTTPResponseInfo; const Msg: string; StatusCode: Integer = 400);
  end;

var
  Form2: TForm2;

implementation

{$R *.dfm}

function FindWorkspaceRoot(const StartDir: string): string;
var
  CurrentDir: string;
  ParentDir: string;
begin
  CurrentDir := ExcludeTrailingPathDelimiter(StartDir);
  while CurrentDir <> '' do
  begin
    if DirectoryExists(TPath.Combine(CurrentDir, 'Cliente')) and
       DirectoryExists(TPath.Combine(CurrentDir, 'Servidor')) then
      Exit(CurrentDir);

    ParentDir := TPath.GetDirectoryName(CurrentDir);
    if (ParentDir = '') or SameText(ParentDir, CurrentDir) then
      Break;
    CurrentDir := ParentDir;
  end;

  Result := ExcludeTrailingPathDelimiter(StartDir);
end;

function ResolveDatabasePath: string;
var
  WorkspaceRoot: string;
begin
  WorkspaceRoot := FindWorkspaceRoot(ExtractFilePath(ParamStr(0)));
  Result := TPath.Combine(WorkspaceRoot, TPath.Combine('BD', 'prueba.db'));
end;

class function TForm2.JString(const Obj: TJSONObject; const Name: string): string;
var
  Value: TJSONValue;
begin
  Result := '';
  if Obj = nil then
    Exit;
  Value := Obj.Values[Name];
  if Assigned(Value) then
    Result := Value.Value;
end;

class function TForm2.JInteger(const Obj: TJSONObject; const Name: string): Integer;
begin
  Result := StrToIntDef(JString(Obj, Name), 0);
end;

class function TForm2.JFloat(const Obj: TJSONObject; const Name: string): Double;
begin
  Result := StrToFloatDef(JString(Obj, Name), 0, TFormatSettings.Invariant);
end;

procedure TForm2.FormCreate(Sender: TObject);
begin
  ClientWidth := 520;
  ClientHeight := 190;

  FpnlStatus := TPanel.Create(Self);
  FpnlStatus.Parent := Self;
  FpnlStatus.Align := alTop;
  FpnlStatus.Height := 56;
  FpnlStatus.BevelOuter := bvNone;
  FpnlStatus.Color := clWhite;
  FpnlStatus.ParentBackground := False;

  FlblStatus := TLabel.Create(Self);
  FlblStatus.Parent := FpnlStatus;
  FlblStatus.Left := 12;
  FlblStatus.Top := 14;
  FlblStatus.Font.Size := 11;
  FlblStatus.Font.Style := [fsBold];
  FlblStatus.Font.Name := 'Segoe UI';
  FlblStatus.ParentFont := False;
  FlblStatus.Caption := 'Servidor de datos listo';
  FlblStatus.Font.Color := clGreen;

  FbtnIniciar := TButton.Create(Self);
  FbtnIniciar.Parent := Self;
  FbtnIniciar.Left := 24;
  FbtnIniciar.Top := 70;
  FbtnIniciar.Width := 210;
  FbtnIniciar.Height := 32;
  FbtnIniciar.Caption := 'Iniciar / Verificar BD';
  FbtnIniciar.OnClick := BtnIniciarClick;

  FbtnDetener := TButton.Create(Self);
  FbtnDetener.Parent := Self;
  FbtnDetener.Left := 252;
  FbtnDetener.Top := 70;
  FbtnDetener.Width := 210;
  FbtnDetener.Height := 32;
  FbtnDetener.Caption := 'Cerrar servidor';
  FbtnDetener.OnClick := BtnDetenerClick;

  FlblDB := TLabel.Create(Self);
  FlblDB.Parent := Self;
  FlblDB.Left := 12;
  FlblDB.Top := 118;
  FlblDB.AutoSize := True;
  FlblDB.Caption := 'BD: inicializando...';

  IniciarDB;
  StartServer;
end;

procedure TForm2.StartServer;
begin
  if Assigned(FServer) then
  begin
    if not FServer.Active then
      FServer.Active := True;
    Exit;
  end;

  FServer := TIdHTTPServer.Create(Self);
  FServer.DefaultPort := 8080;
  FServer.OnCommandGet := ServerCommandGet;
  FServer.OnCommandOther := ServerCommandOther;
  FServer.Active := True;
end;

procedure TForm2.StopServer;
begin
  if Assigned(FServer) then
    FServer.Active := False;
end;

procedure TForm2.IniciarDB;
var
  qry: TFDQuery;
begin
  try
    FDriver := TFDPhysSQLiteDriverLink.Create(Self);
    FConn := TFDConnection.Create(Self);
    FConn.DriverName := 'SQLite';
    FConn.LoginPrompt := False;
    FDBPath := ResolveDatabasePath;
    FConn.Params.Values['Database'] := FDBPath;
    FConn.Connected := True;
    FConn.ExecSQL('PRAGMA foreign_keys=ON');

    if not SchemaMatchesExpected then
      RecreateSchema;

    qry := TFDQuery.Create(nil);
    try
      qry.Connection := FConn;
      qry.SQL.Text := 'SELECT COUNT(*) FROM CLIENTES';
      qry.Open;
      FlblDB.Caption := 'BD: ' + FDBPath + sLineBreak + 'Clientes: ' + qry.Fields[0].AsString + ' registros';
      FlblDB.Font.Color := clGreen;
    finally
      qry.Free;
    end;
  except
    on E: Exception do
    begin
      FlblDB.Caption := 'ERROR: ' + E.Message;
      FlblDB.Font.Color := clRed;
      FlblStatus.Caption := 'Error al iniciar BD';
      FlblStatus.Font.Color := clRed;
    end;
  end;
end;

function TForm2.SchemaMatchesExpected: Boolean;
var
  qry: TFDQuery;

  function TableHasColumns(const TableName: string; const Columns: array of string): Boolean;
  var
    Index: Integer;
    Required: string;
    CurrentSchema: string;
  begin
    qry.Close;
    qry.SQL.Text := 'PRAGMA table_info(' + TableName + ')';
    qry.Open;
    if qry.IsEmpty then
      Exit(False);

    CurrentSchema := '';
    while not qry.Eof do
    begin
      CurrentSchema := CurrentSchema + qry.FieldByName('name').AsString + ';';
      qry.Next;
    end;

    for Index := Low(Columns) to High(Columns) do
    begin
      Required := Columns[Index] + ';';
      if Pos(Required, CurrentSchema) = 0 then
        Exit(False);
    end;
    Result := True;
  end;

  function TableColumnType(const TableName, ColumnName: string): string;
  begin
    Result := '';
    qry.Close;
    qry.SQL.Text := 'PRAGMA table_info(' + TableName + ')';
    qry.Open;
    while not qry.Eof do
    begin
      if SameText(qry.FieldByName('name').AsString, ColumnName) then
        Exit(UpperCase(Trim(qry.FieldByName('type').AsString)));
      qry.Next;
    end;
  end;
begin
  Result := False;
  qry := TFDQuery.Create(nil);
  try
    qry.Connection := FConn;
    Result :=
      TableHasColumns('CLIENTES', ['CLIENTE', 'NOMBRE_CLIENTE', 'TELEFONO', 'DIRECCION']) and
      TableHasColumns('PRODUCTOS', ['PRODUCTO', 'NOMBRE_PRODUCTO', 'VALOR']) and
      TableHasColumns('CABEZA_FACTURA', ['NUMERO', 'FECHA', 'CLIENTE', 'TOTAL']) and
      TableHasColumns('DETALLE_FACTURA', ['ID', 'NUMERO', 'PRODUCTO', 'CANTIDAD', 'VALOR']) and
      SameText(TableColumnType('CLIENTES', 'NOMBRE_CLIENTE'), 'VARCHAR(100)') and
      SameText(TableColumnType('CLIENTES', 'TELEFONO'), 'VARCHAR(30)') and
      SameText(TableColumnType('CLIENTES', 'DIRECCION'), 'VARCHAR(250)') and
      SameText(TableColumnType('PRODUCTOS', 'NOMBRE_PRODUCTO'), 'VARCHAR(100)') and
      SameText(TableColumnType('CABEZA_FACTURA', 'FECHA'), 'VARCHAR(10)');
  finally
    qry.Free;
  end;
end;

procedure TForm2.RecreateSchema;
begin
  FConn.ExecSQL('DROP TABLE IF EXISTS DETALLE_FACTURA');
  FConn.ExecSQL('DROP TABLE IF EXISTS CABEZA_FACTURA');
  FConn.ExecSQL('DROP TABLE IF EXISTS PRODUCTOS');
  FConn.ExecSQL('DROP TABLE IF EXISTS CLIENTES');

  FConn.ExecSQL(
    'CREATE TABLE CLIENTES (' +
    '  CLIENTE        INTEGER PRIMARY KEY AUTOINCREMENT,' +
    '  NOMBRE_CLIENTE  VARCHAR(100) NOT NULL,' +
    '  TELEFONO        VARCHAR(30),' +
    '  DIRECCION       VARCHAR(250))');

  FConn.ExecSQL(
    'CREATE TABLE PRODUCTOS (' +
    '  PRODUCTO        INTEGER PRIMARY KEY AUTOINCREMENT,' +
    '  NOMBRE_PRODUCTO VARCHAR(100) NOT NULL,' +
    '  VALOR           REAL NOT NULL DEFAULT 0)');

  FConn.ExecSQL(
    'CREATE TABLE CABEZA_FACTURA (' +
    '  NUMERO  INTEGER PRIMARY KEY AUTOINCREMENT,' +
    '  FECHA   VARCHAR(10) NOT NULL,' +
    '  CLIENTE INTEGER NOT NULL,' +
    '  TOTAL   REAL NOT NULL DEFAULT 0,' +
    '  FOREIGN KEY (CLIENTE) REFERENCES CLIENTES(CLIENTE))');

  FConn.ExecSQL(
    'CREATE TABLE DETALLE_FACTURA (' +
    '  ID       INTEGER PRIMARY KEY AUTOINCREMENT,' +
    '  NUMERO   INTEGER NOT NULL,' +
    '  PRODUCTO INTEGER NOT NULL,' +
    '  CANTIDAD INTEGER NOT NULL DEFAULT 1,' +
    '  VALOR    REAL NOT NULL DEFAULT 0,' +
    '  FOREIGN KEY (NUMERO) REFERENCES CABEZA_FACTURA(NUMERO),' +
    '  FOREIGN KEY (PRODUCTO) REFERENCES PRODUCTOS(PRODUCTO))');
end;

function TForm2.QueryToJson(const SQLText: string; const Fields: array of string): string;
var
  qry: TFDQuery;
  arr: TJSONArray;
  obj: TJSONObject;
  Index: Integer;
begin
  qry := TFDQuery.Create(nil);
  arr := TJSONArray.Create;
  try
    qry.Connection := FConn;
    qry.SQL.Text := SQLText;
    qry.Open;
    while not qry.Eof do
    begin
      obj := TJSONObject.Create;
      for Index := Low(Fields) to High(Fields) do
      begin
        if qry.FieldByName(Fields[Index]).DataType in [ftInteger, ftLargeint] then
          obj.AddPair(Fields[Index], TJSONNumber.Create(qry.FieldByName(Fields[Index]).AsLargeInt))
        else if qry.FieldByName(Fields[Index]).DataType in [ftFloat, ftCurrency, ftFMTBcd] then
          obj.AddPair(Fields[Index], TJSONNumber.Create(qry.FieldByName(Fields[Index]).AsFloat))
        else
          obj.AddPair(Fields[Index], qry.FieldByName(Fields[Index]).AsString);
      end;
      arr.AddElement(obj);
      qry.Next;
    end;
    Result := arr.ToJSON;
  finally
    arr.Free;
    qry.Free;
  end;
end;

function TForm2.CountRows(const SQLText: string; const IdValue: Integer): Integer;
var
  qry: TFDQuery;
begin
  qry := TFDQuery.Create(nil);
  try
    qry.Connection := FConn;
    qry.SQL.Text := SQLText;
    qry.ParamByName('P_ID').AsInteger := IdValue;
    qry.Open;
    Result := qry.Fields[0].AsInteger;
  finally
    qry.Free;
  end;
end;

function TForm2.ReadBody(ARequestInfo: TIdHTTPRequestInfo): string;
var
  Bytes: TBytes;
begin
  Result := '';
  if (ARequestInfo.PostStream <> nil) and (ARequestInfo.PostStream.Size > 0) then
  begin
    SetLength(Bytes, ARequestInfo.PostStream.Size);
    ARequestInfo.PostStream.Position := 0;
    ARequestInfo.PostStream.ReadBuffer(Bytes[0], Length(Bytes));
    Result := TEncoding.UTF8.GetString(Bytes);
  end;
end;

procedure TForm2.SendText(AResponseInfo: TIdHTTPResponseInfo; const Text: string; const ContentType: string; StatusCode: Integer);
begin
  AResponseInfo.ResponseNo := StatusCode;
  AResponseInfo.ContentType := ContentType;
  AResponseInfo.ContentText := Text;
end;

procedure TForm2.SendError(AResponseInfo: TIdHTTPResponseInfo; const Msg: string; StatusCode: Integer);
begin
  SendText(AResponseInfo, Msg, 'text/plain; charset=utf-8', StatusCode);
end;

function TForm2.SaveCliente(const Body: TJSONObject): Integer;
var
  qry: TFDQuery;
  IdValue: Integer;
begin
  Result := 0;
  qry := TFDQuery.Create(nil);
  try
    qry.Connection := FConn;
    IdValue := JInteger(Body, 'CLIENTE');
    if Trim(JString(Body, 'NOMBRE_CLIENTE')) = '' then
      raise Exception.Create('El nombre del cliente es obligatorio.');
    if IdValue = 0 then
    begin
      qry.SQL.Text := 'INSERT INTO CLIENTES (NOMBRE_CLIENTE, TELEFONO, DIRECCION) VALUES (:NOMBRE_CLIENTE, :TELEFONO, :DIRECCION)';
      qry.ParamByName('NOMBRE_CLIENTE').AsString := JString(Body, 'NOMBRE_CLIENTE');
      qry.ParamByName('TELEFONO').AsString := JString(Body, 'TELEFONO');
      qry.ParamByName('DIRECCION').AsString := JString(Body, 'DIRECCION');
      qry.ExecSQL;
      qry.SQL.Text := 'SELECT last_insert_rowid()';
      qry.Open;
      Result := qry.Fields[0].AsInteger;
    end
    else
    begin
      qry.SQL.Text := 'UPDATE CLIENTES SET NOMBRE_CLIENTE = :NOMBRE_CLIENTE, TELEFONO = :TELEFONO, DIRECCION = :DIRECCION WHERE CLIENTE = :CLIENTE';
      qry.ParamByName('CLIENTE').AsInteger := IdValue;
      qry.ParamByName('NOMBRE_CLIENTE').AsString := JString(Body, 'NOMBRE_CLIENTE');
      qry.ParamByName('TELEFONO').AsString := JString(Body, 'TELEFONO');
      qry.ParamByName('DIRECCION').AsString := JString(Body, 'DIRECCION');
      qry.ExecSQL;
      Result := IdValue;
    end;
  finally
    qry.Free;
  end;
end;

function TForm2.SaveProducto(const Body: TJSONObject): Integer;
var
  qry: TFDQuery;
  IdValue: Integer;
begin
  Result := 0;
  qry := TFDQuery.Create(nil);
  try
    qry.Connection := FConn;
    IdValue := JInteger(Body, 'PRODUCTO');
    if Trim(JString(Body, 'NOMBRE_PRODUCTO')) = '' then
      raise Exception.Create('El nombre del producto es obligatorio.');
    if IdValue = 0 then
    begin
      qry.SQL.Text := 'INSERT INTO PRODUCTOS (NOMBRE_PRODUCTO, VALOR) VALUES (:NOMBRE_PRODUCTO, :VALOR)';
      qry.ParamByName('NOMBRE_PRODUCTO').AsString := JString(Body, 'NOMBRE_PRODUCTO');
      qry.ParamByName('VALOR').AsFloat := JFloat(Body, 'VALOR');
      qry.ExecSQL;
      qry.SQL.Text := 'SELECT last_insert_rowid()';
      qry.Open;
      Result := qry.Fields[0].AsInteger;
    end
    else
    begin
      qry.SQL.Text := 'UPDATE PRODUCTOS SET NOMBRE_PRODUCTO = :NOMBRE_PRODUCTO, VALOR = :VALOR WHERE PRODUCTO = :PRODUCTO';
      qry.ParamByName('PRODUCTO').AsInteger := IdValue;
      qry.ParamByName('NOMBRE_PRODUCTO').AsString := JString(Body, 'NOMBRE_PRODUCTO');
      qry.ParamByName('VALOR').AsFloat := JFloat(Body, 'VALOR');
      qry.ExecSQL;
      Result := IdValue;
    end;
  finally
    qry.Free;
  end;
end;

function TForm2.SaveFactura(const Body: TJSONObject): Integer;
var
  qry: TFDQuery;
  IdValue: Integer;
begin
  Result := 0;
  qry := TFDQuery.Create(nil);
  try
    qry.Connection := FConn;
    IdValue := JInteger(Body, 'NUMERO');
    if JInteger(Body, 'CLIENTE') = 0 then
      raise Exception.Create('Debes seleccionar un cliente para la factura.');
    if IdValue = 0 then
    begin
      qry.SQL.Text := 'INSERT INTO CABEZA_FACTURA (FECHA, CLIENTE, TOTAL) VALUES (:FECHA, :CLIENTE, :TOTAL)';
      qry.ParamByName('FECHA').AsString := JString(Body, 'FECHA');
      qry.ParamByName('CLIENTE').AsInteger := JInteger(Body, 'CLIENTE');
      qry.ParamByName('TOTAL').AsFloat := JFloat(Body, 'TOTAL');
      qry.ExecSQL;
      qry.SQL.Text := 'SELECT last_insert_rowid()';
      qry.Open;
      Result := qry.Fields[0].AsInteger;
    end
    else
    begin
      qry.SQL.Text := 'UPDATE CABEZA_FACTURA SET FECHA = :FECHA, CLIENTE = :CLIENTE, TOTAL = :TOTAL WHERE NUMERO = :NUMERO';
      qry.ParamByName('NUMERO').AsInteger := IdValue;
      qry.ParamByName('FECHA').AsString := JString(Body, 'FECHA');
      qry.ParamByName('CLIENTE').AsInteger := JInteger(Body, 'CLIENTE');
      qry.ParamByName('TOTAL').AsFloat := JFloat(Body, 'TOTAL');
      qry.ExecSQL;
      Result := IdValue;
    end;
  finally
    qry.Free;
  end;
end;

function TForm2.SaveDetalle(const Body: TJSONObject): Integer;
var
  qry: TFDQuery;
  IdValue: Integer;
begin
  Result := 0;
  qry := TFDQuery.Create(nil);
  try
    qry.Connection := FConn;
    IdValue := JInteger(Body, 'ID');
    if JInteger(Body, 'NUMERO') = 0 then
      raise Exception.Create('El detalle debe estar asociado a una factura.');
    if JInteger(Body, 'PRODUCTO') = 0 then
      raise Exception.Create('Debes seleccionar un producto para el detalle.');
    if JInteger(Body, 'CANTIDAD') <= 0 then
      raise Exception.Create('La cantidad debe ser mayor que cero.');
    if JFloat(Body, 'VALOR') < 0 then
      raise Exception.Create('El precio no puede ser negativo.');
    if IdValue = 0 then
    begin
      qry.SQL.Text := 'INSERT INTO DETALLE_FACTURA (NUMERO, PRODUCTO, CANTIDAD, VALOR) VALUES (:NUMERO, :PRODUCTO, :CANTIDAD, :VALOR)';
      qry.ParamByName('NUMERO').AsInteger := JInteger(Body, 'NUMERO');
      qry.ParamByName('PRODUCTO').AsInteger := JInteger(Body, 'PRODUCTO');
      qry.ParamByName('CANTIDAD').AsInteger := JInteger(Body, 'CANTIDAD');
      qry.ParamByName('VALOR').AsFloat := JFloat(Body, 'VALOR');
      qry.ExecSQL;
      qry.SQL.Text := 'SELECT last_insert_rowid()';
      qry.Open;
      Result := qry.Fields[0].AsInteger;
    end
    else
    begin
      qry.SQL.Text := 'UPDATE DETALLE_FACTURA SET NUMERO = :NUMERO, PRODUCTO = :PRODUCTO, CANTIDAD = :CANTIDAD, VALOR = :VALOR WHERE ID = :ID';
      qry.ParamByName('ID').AsInteger := IdValue;
      qry.ParamByName('NUMERO').AsInteger := JInteger(Body, 'NUMERO');
      qry.ParamByName('PRODUCTO').AsInteger := JInteger(Body, 'PRODUCTO');
      qry.ParamByName('CANTIDAD').AsInteger := JInteger(Body, 'CANTIDAD');
      qry.ParamByName('VALOR').AsFloat := JFloat(Body, 'VALOR');
      qry.ExecSQL;
      Result := IdValue;
    end;
  finally
    qry.Free;
  end;
end;

procedure TForm2.DeleteCliente(const Body: TJSONObject);
var
  ClientId: Integer;
  qry: TFDQuery;
begin
  ClientId := JInteger(Body, 'CLIENTE');
  if CountRows('SELECT COUNT(*) FROM CABEZA_FACTURA WHERE CLIENTE = :P_ID', ClientId) > 0 then
    raise Exception.Create('Debes eliminar primero las facturas de este cliente.');
  qry := TFDQuery.Create(nil);
  try
    qry.Connection := FConn;
    qry.SQL.Text := 'DELETE FROM CLIENTES WHERE CLIENTE = :ID';
    qry.ParamByName('ID').AsInteger := ClientId;
    qry.ExecSQL;
  finally
    qry.Free;
  end;
end;

procedure TForm2.DeleteProducto(const Body: TJSONObject);
var
  ProductId: Integer;
  qry: TFDQuery;
begin
  ProductId := JInteger(Body, 'PRODUCTO');
  if CountRows('SELECT COUNT(*) FROM DETALLE_FACTURA WHERE PRODUCTO = :P_ID', ProductId) > 0 then
    raise Exception.Create('Debes eliminar primero los detalles donde se usa este producto.');
  qry := TFDQuery.Create(nil);
  try
    qry.Connection := FConn;
    qry.SQL.Text := 'DELETE FROM PRODUCTOS WHERE PRODUCTO = :ID';
    qry.ParamByName('ID').AsInteger := ProductId;
    qry.ExecSQL;
  finally
    qry.Free;
  end;
end;

procedure TForm2.DeleteFactura(const Body: TJSONObject);
var
  NumeroFactura: Integer;
  qry: TFDQuery;
begin
  NumeroFactura := JInteger(Body, 'NUMERO');
  if CountRows('SELECT COUNT(*) FROM DETALLE_FACTURA WHERE NUMERO = :P_ID', NumeroFactura) > 0 then
    raise Exception.Create('Debes eliminar primero los detalles de esta factura.');
  qry := TFDQuery.Create(nil);
  try
    qry.Connection := FConn;
    qry.SQL.Text := 'DELETE FROM CABEZA_FACTURA WHERE NUMERO = :ID';
    qry.ParamByName('ID').AsInteger := NumeroFactura;
    qry.ExecSQL;
  finally
    qry.Free;
  end;
end;

procedure TForm2.DeleteDetalle(const Body: TJSONObject);
var
  DetailId: Integer;
  qry: TFDQuery;
begin
  DetailId := JInteger(Body, 'ID');
  qry := TFDQuery.Create(nil);
  try
    qry.Connection := FConn;
    qry.SQL.Text := 'DELETE FROM DETALLE_FACTURA WHERE ID = :ID';
    qry.ParamByName('ID').AsInteger := DetailId;
    qry.ExecSQL;
  finally
    qry.Free;
  end;
end;

procedure TForm2.ServerCommandGet(AContext: TIdContext; ARequestInfo: TIdHTTPRequestInfo; AResponseInfo: TIdHTTPResponseInfo);
begin
  try
    if SameText(ARequestInfo.Document, '/health') then
      SendText(AResponseInfo, 'OK', 'text/plain; charset=utf-8')
    else if SameText(ARequestInfo.Document, '/clientes') then
      SendText(AResponseInfo, QueryToJson('SELECT CLIENTE, NOMBRE_CLIENTE, TELEFONO, DIRECCION FROM CLIENTES ORDER BY CLIENTE', ['CLIENTE', 'NOMBRE_CLIENTE', 'TELEFONO', 'DIRECCION']))
    else if SameText(ARequestInfo.Document, '/productos') then
      SendText(AResponseInfo, QueryToJson('SELECT PRODUCTO, NOMBRE_PRODUCTO, VALOR FROM PRODUCTOS ORDER BY PRODUCTO', ['PRODUCTO', 'NOMBRE_PRODUCTO', 'VALOR']))
    else if SameText(ARequestInfo.Document, '/facturas') then
      SendText(AResponseInfo, QueryToJson('SELECT NUMERO, FECHA, CLIENTE, TOTAL FROM CABEZA_FACTURA ORDER BY NUMERO', ['NUMERO', 'FECHA', 'CLIENTE', 'TOTAL']))
    else if SameText(ARequestInfo.Document, '/detalles') then
    begin
      SendText(AResponseInfo, QueryToJson('SELECT ID, NUMERO, PRODUCTO, CANTIDAD, VALOR FROM DETALLE_FACTURA ORDER BY NUMERO, ID', ['ID', 'NUMERO', 'PRODUCTO', 'CANTIDAD', 'VALOR']));
    end
    else
      SendError(AResponseInfo, 'Ruta no encontrada', 404);
  except
    on E: Exception do
      SendError(AResponseInfo, E.Message, 400);
  end;
end;

procedure TForm2.ServerCommandOther(AContext: TIdContext; ARequestInfo: TIdHTTPRequestInfo; AResponseInfo: TIdHTTPResponseInfo);
var
  BodyText: string;
  Json: TJSONValue;
  Obj: TJSONObject;
  RespObj: TJSONObject;
  NewId: Integer;
begin
  BodyText := ReadBody(ARequestInfo);
  Json := TJSONObject.ParseJSONValue(BodyText);
  try
    if not (Json is TJSONObject) then
      raise Exception.Create('JSON invalido.');
    Obj := TJSONObject(Json);

    if SameText(ARequestInfo.Document, '/cliente/save') then
    begin
      NewId := SaveCliente(Obj);
      RespObj := TJSONObject.Create;
      try
        RespObj.AddPair('CLIENTE', TJSONNumber.Create(NewId));
        SendText(AResponseInfo, RespObj.ToJSON);
      finally
        RespObj.Free;
      end;
    end
    else if SameText(ARequestInfo.Document, '/producto/save') then
    begin
      NewId := SaveProducto(Obj);
      RespObj := TJSONObject.Create;
      try
        RespObj.AddPair('PRODUCTO', TJSONNumber.Create(NewId));
        SendText(AResponseInfo, RespObj.ToJSON);
      finally
        RespObj.Free;
      end;
    end
    else if SameText(ARequestInfo.Document, '/factura/save') then
    begin
      NewId := SaveFactura(Obj);
      RespObj := TJSONObject.Create;
      try
        RespObj.AddPair('NUMERO', TJSONNumber.Create(NewId));
        SendText(AResponseInfo, RespObj.ToJSON);
      finally
        RespObj.Free;
      end;
    end
    else if SameText(ARequestInfo.Document, '/detalle/save') then
    begin
      NewId := SaveDetalle(Obj);
      RespObj := TJSONObject.Create;
      try
        RespObj.AddPair('ID', TJSONNumber.Create(NewId));
        SendText(AResponseInfo, RespObj.ToJSON);
      finally
        RespObj.Free;
      end;
    end
    else if SameText(ARequestInfo.Document, '/cliente/delete') then
    begin
      DeleteCliente(Obj);
      SendText(AResponseInfo, '{"OK":true}');
    end
    else if SameText(ARequestInfo.Document, '/producto/delete') then
    begin
      DeleteProducto(Obj);
      SendText(AResponseInfo, '{"OK":true}');
    end
    else if SameText(ARequestInfo.Document, '/factura/delete') then
    begin
      DeleteFactura(Obj);
      SendText(AResponseInfo, '{"OK":true}');
    end
    else if SameText(ARequestInfo.Document, '/detalle/delete') then
    begin
      DeleteDetalle(Obj);
      SendText(AResponseInfo, '{"OK":true}');
    end
    else
      SendError(AResponseInfo, 'Ruta no encontrada', 404);
  except
    on E: Exception do
      SendError(AResponseInfo, E.Message, 400);
  end;
  Json.Free;
end;

procedure TForm2.FormDestroy(Sender: TObject);
begin
  StopServer;
  if Assigned(FConn) and FConn.Connected then
    FConn.Connected := False;
end;

procedure TForm2.BtnIniciarClick(Sender: TObject);
begin
  if Assigned(FConn) and FConn.Connected then
    FConn.Connected := False;
  IniciarDB;
  if Assigned(FServer) and not FServer.Active then
    FServer.Active := True;
  FlblStatus.Caption := 'Servidor activo  |  API: http://127.0.0.1:8080';
  FlblStatus.Font.Color := clGreen;
end;

procedure TForm2.BtnDetenerClick(Sender: TObject);
begin
  Close;
end;

end.
