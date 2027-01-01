unit uAtualizacao;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils;

const
  URL_API_ULTIMA_RELEASE =
    'https://api.github.com/repos/EduardoCheiroso/BFA---Analises-Funcionais/releases/latest';
  URL_PAGINA_RELEASES =
    'https://github.com/EduardoCheiroso/BFA---Analises-Funcionais/releases';
  TIMEOUT_ATUALIZACAO_MS = 10000;

type
  TStatusAtualizacao = (
    saDisponivel,
    saAtualizado,
    saSemRelease,
    saErroRede,
    saErroResposta
  );

  TResultadoAtualizacao = record
    Status: TStatusAtualizacao;
    VersaoAtual: string;
    VersaoRemota: string;
    TituloRelease: string;
    Notas: string;
    UrlHtml: string;
    CodigoHTTP: Integer;
    MensagemErro: string;
  end;

  TCallbackAtualizacao = procedure(const Res: TResultadoAtualizacao) of object;

  { TThreadVerificarAtualizacao — executa a consulta HTTPS fora da thread de UI }
  TThreadVerificarAtualizacao = class(TThread)
  private
    FVersaoAtual: string;
    FResultado: TResultadoAtualizacao;
    FAoConcluir: TCallbackAtualizacao;
    procedure NotificarNaUI;
  protected
    procedure Execute; override;
  public
    constructor Create(const AVersaoAtual: string; AAoConcluir: TCallbackAtualizacao);
    procedure DesvincularCallback;
  end;

function NormalizarVersao(const S: string): string;
function CompararVersoes(const A, B: string): Integer;
function VerificarAtualizacaoSincrono(const VersaoAtual: string): TResultadoAtualizacao;

implementation

uses
  {$IFDEF WINDOWS}
  Windows, WinInet,
  {$ELSE}
  fphttpclient, opensslsockets,
  {$ENDIF}
  fpjson, jsonparser;

function NormalizarVersao(const S: string): string;
var
  T: string;
begin
  T := Trim(S);
  if (Length(T) > 1) and ((T[1] = 'v') or (T[1] = 'V')) and (T[2] in ['0'..'9']) then
    Delete(T, 1, 1);
  Result := T;
end;

procedure ExtrairPartesVersao(const S: string; out Major, Minor, Patch: Integer; out EhPreRelease: Boolean);
var
  Norm, ParteNum, Seg: string;
  PosTraco, PosMais, P1, P2: SizeInt;
begin
  Major := 0;
  Minor := 0;
  Patch := 0;
  EhPreRelease := False;

  Norm := NormalizarVersao(S);
  PosMais := Pos('+', Norm);
  if PosMais > 0 then
    Norm := Copy(Norm, 1, PosMais - 1);

  PosTraco := Pos('-', Norm);
  if PosTraco > 0 then
  begin
    EhPreRelease := True;
    ParteNum := Copy(Norm, 1, PosTraco - 1);
  end
  else
    ParteNum := Norm;

  P1 := Pos('.', ParteNum);
  if P1 = 0 then
  begin
    Major := StrToIntDef(ParteNum, 0);
    Exit;
  end;

  Major := StrToIntDef(Copy(ParteNum, 1, P1 - 1), 0);
  Seg := Copy(ParteNum, P1 + 1, Length(ParteNum));
  P2 := Pos('.', Seg);
  if P2 = 0 then
  begin
    Minor := StrToIntDef(Seg, 0);
    Exit;
  end;

  Minor := StrToIntDef(Copy(Seg, 1, P2 - 1), 0);
  Patch := StrToIntDef(Copy(Seg, P2 + 1, Length(Seg)), 0);
end;

function CompararVersoes(const A, B: string): Integer;
var
  MajA, MinA, PatA, MajB, MinB, PatB: Integer;
  PreA, PreB: Boolean;
begin
  ExtrairPartesVersao(A, MajA, MinA, PatA, PreA);
  ExtrairPartesVersao(B, MajB, MinB, PatB, PreB);

  if MajA <> MajB then
    Exit(MajA - MajB);
  if MinA <> MinB then
    Exit(MinA - MinB);
  if PatA <> PatB then
    Exit(PatA - PatB);

  // Versão estável é considerada mais recente que pré-lançamento com mesmo número
  if PreA <> PreB then
  begin
    if PreA then
      Exit(-1)
    else
      Exit(1);
  end;

  Result := 0;
end;

{$IFDEF WINDOWS}
function BaixarJsonHTTPS(const Url, UserAgent: string; out CorpoUTF8: string;
  out CodigoHTTP: Integer; out ErroMsg: string): Boolean;
const
  MAX_BYTES_RESPOSTA = 1024 * 1024; // 1 MB
var
  hNet, hUrl: HINTERNET;
  AgentW, UrlW, HeadersW: UnicodeString;
  TimeoutVal, Flags, StatusCode, BufLen, Idx, Lidos: DWORD;
  Buffer: array[0..8191] of Byte;
  MS: TMemoryStream;
  ErrCode: DWORD;
begin
  Result := False;
  CorpoUTF8 := '';
  CodigoHTTP := 0;
  ErroMsg := '';

  AgentW := UTF8Decode(UserAgent);
  UrlW := UTF8Decode(Url);
  HeadersW := UTF8Decode('Accept: application/vnd.github+json' + #13#10);

  hNet := InternetOpenW(PWideChar(AgentW), INTERNET_OPEN_TYPE_PRECONFIG, nil, nil, 0);
  if hNet = nil then
  begin
    ErroMsg := 'Não foi possível inicializar a conexão de rede do Windows.';
    Exit;
  end;

  try
    TimeoutVal := TIMEOUT_ATUALIZACAO_MS;
    InternetSetOptionW(hNet, INTERNET_OPTION_CONNECT_TIMEOUT, @TimeoutVal, SizeOf(TimeoutVal));
    InternetSetOptionW(hNet, INTERNET_OPTION_SEND_TIMEOUT, @TimeoutVal, SizeOf(TimeoutVal));
    InternetSetOptionW(hNet, INTERNET_OPTION_RECEIVE_TIMEOUT, @TimeoutVal, SizeOf(TimeoutVal));

    Flags := DWORD(INTERNET_FLAG_RELOAD) or DWORD(INTERNET_FLAG_SECURE) or
      DWORD(INTERNET_FLAG_NO_CACHE_WRITE) or DWORD(INTERNET_FLAG_PRAGMA_NOCACHE);

    hUrl := InternetOpenUrlW(hNet, PWideChar(UrlW), PWideChar(HeadersW),
      DWORD(Length(HeadersW)), Flags, 0);
    if hUrl = nil then
    begin
      ErrCode := GetLastError;
      if ErrCode = ERROR_INTERNET_TIMEOUT then
        ErroMsg := 'Tempo esgotado ao tentar conectar ao servidor de atualizações.'
      else
        ErroMsg := 'Não foi possível conectar ao GitHub. Verifique sua conexão com a internet.';
      Exit;
    end;

    try
      StatusCode := 0;
      BufLen := SizeOf(StatusCode);
      Idx := 0;
      if HttpQueryInfoW(hUrl, HTTP_QUERY_STATUS_CODE or HTTP_QUERY_FLAG_NUMBER,
        @StatusCode, BufLen, Idx) then
        CodigoHTTP := Integer(StatusCode);

      MS := TMemoryStream.Create;
      try
        repeat
          Lidos := 0;
          if not InternetReadFile(hUrl, @Buffer[0], SizeOf(Buffer), Lidos) then
          begin
            ErrCode := GetLastError;
            if ErrCode = ERROR_INTERNET_TIMEOUT then
              ErroMsg := 'Tempo esgotado ao receber dados do servidor de atualizações.'
            else
              ErroMsg := 'Falha durante a leitura da resposta do servidor.';
            Exit;
          end;
          if Lidos > 0 then
          begin
            if MS.Size + Int64(Lidos) > MAX_BYTES_RESPOSTA then
              Break;
            MS.WriteBuffer(Buffer[0], Lidos);
          end;
        until Lidos = 0;

        if MS.Size > 0 then
        begin
          SetLength(CorpoUTF8, MS.Size);
          MS.Position := 0;
          MS.ReadBuffer(CorpoUTF8[1], MS.Size);
        end;
        Result := True;
      finally
        MS.Free;
      end;
    finally
      InternetCloseHandle(hUrl);
    end;
  finally
    InternetCloseHandle(hNet);
  end;
end;
{$ELSE}
function BaixarJsonHTTPS(const Url, UserAgent: string; out CorpoUTF8: string;
  out CodigoHTTP: Integer; out ErroMsg: string): Boolean;
var
  Cliente: TFPHTTPClient;
  Resp: TStringStream;
  MsgLow: string;
begin
  Result := False;
  CorpoUTF8 := '';
  CodigoHTTP := 0;
  ErroMsg := '';

  Cliente := TFPHTTPClient.Create(nil);
  Resp := TStringStream.Create('');
  try
    try
      Cliente.AllowRedirect := True;
      Cliente.ConnectTimeout := TIMEOUT_ATUALIZACAO_MS;
      Cliente.IOTimeout := TIMEOUT_ATUALIZACAO_MS;
      Cliente.AddHeader('User-Agent', UserAgent);
      Cliente.AddHeader('Accept', 'application/vnd.github+json');

      Cliente.HTTPMethod('GET', Url, Resp, []);
      CodigoHTTP := Cliente.ResponseStatusCode;
      CorpoUTF8 := Resp.DataString;
      Result := True;
    except
      on E: Exception do
      begin
        MsgLow := LowerCase(E.Message);
        if (Pos('timed out', MsgLow) > 0) or (Pos('timeout', MsgLow) > 0) then
          ErroMsg := 'Tempo esgotado ao tentar conectar ao servidor de atualizações.'
        else if (Pos('ssl', MsgLow) > 0) or (Pos('openssl', MsgLow) > 0) then
          ErroMsg := 'Não foi possível estabelecer conexão segura (HTTPS/TLS). Verifique se o OpenSSL está disponível no sistema.'
        else
          ErroMsg := 'Não foi possível conectar ao GitHub. Verifique sua conexão com a internet.';
      end;
    end;
  finally
    Resp.Free;
    Cliente.Free;
  end;
end;
{$ENDIF}

function VerificarAtualizacaoSincrono(const VersaoAtual: string): TResultadoAtualizacao;
var
  UserAgent, Corpo, ErroMsg, TagRemota, UrlHtml: string;
  CodigoHTTP: Integer;
  JData: TJSONData;
  JObj: TJSONObject;
begin
  Result := Default(TResultadoAtualizacao);
  Result.Status := saErroRede;
  Result.VersaoAtual := VersaoAtual;
  Result.UrlHtml := URL_PAGINA_RELEASES;

  UserAgent := 'BFA-Analises-Funcionais/' + NormalizarVersao(VersaoAtual);

  if not BaixarJsonHTTPS(URL_API_ULTIMA_RELEASE, UserAgent, Corpo, CodigoHTTP, ErroMsg) then
  begin
    Result.Status := saErroRede;
    Result.CodigoHTTP := CodigoHTTP;
    Result.MensagemErro := ErroMsg;
    Exit;
  end;

  Result.CodigoHTTP := CodigoHTTP;

  if CodigoHTTP = 404 then
  begin
    Result.Status := saSemRelease;
    Result.MensagemErro :=
      'Nenhuma versão publicada foi encontrada no repositório do GitHub (erro 404).';
    Exit;
  end;

  if CodigoHTTP = 403 then
  begin
    Result.Status := saErroResposta;
    Result.MensagemErro :=
      'O GitHub limitou temporariamente as consultas à API (erro 403). Tente novamente mais tarde.';
    Exit;
  end;

  if CodigoHTTP <> 200 then
  begin
    Result.Status := saErroResposta;
    Result.MensagemErro :=
      Format('O servidor retornou uma resposta inesperada (HTTP %d).', [CodigoHTTP]);
    Exit;
  end;

  JData := nil;
  try
    try
      JData := GetJSON(Corpo);
      if not (JData is TJSONObject) then
      begin
        Result.Status := saErroResposta;
        Result.MensagemErro := 'A resposta recebida do GitHub não está no formato esperado.';
        Exit;
      end;

      JObj := TJSONObject(JData);
      TagRemota := Trim(JObj.Get('tag_name', ''));
      if TagRemota = '' then
      begin
        Result.Status := saErroResposta;
        Result.MensagemErro := 'Não foi possível identificar o número da versão na resposta do GitHub.';
        Exit;
      end;

      Result.VersaoRemota := TagRemota;
      Result.TituloRelease := Trim(JObj.Get('name', ''));
      if Result.TituloRelease = '' then
        Result.TituloRelease := TagRemota;
      Result.Notas := Trim(JObj.Get('body', ''));
      UrlHtml := Trim(JObj.Get('html_url', ''));
      if (Pos('https://', LowerCase(UrlHtml)) = 1) or (Pos('http://', LowerCase(UrlHtml)) = 1) then
        Result.UrlHtml := UrlHtml
      else
        Result.UrlHtml := URL_PAGINA_RELEASES;

      if CompararVersoes(TagRemota, VersaoAtual) > 0 then
        Result.Status := saDisponivel
      else
        Result.Status := saAtualizado;
    except
      on E: Exception do
      begin
        Result.Status := saErroResposta;
        Result.MensagemErro := 'Não foi possível interpretar os dados da atualização retornados pelo GitHub.';
      end;
    end;
  finally
    JData.Free;
  end;
end;

{ TThreadVerificarAtualizacao }

constructor TThreadVerificarAtualizacao.Create(const AVersaoAtual: string;
  AAoConcluir: TCallbackAtualizacao);
begin
  inherited Create(True);
  FreeOnTerminate := True;
  FVersaoAtual := AVersaoAtual;
  FAoConcluir := AAoConcluir;
  Start;
end;

procedure TThreadVerificarAtualizacao.DesvincularCallback;
begin
  FAoConcluir := nil;
  Terminate;
end;

procedure TThreadVerificarAtualizacao.NotificarNaUI;
begin
  if Assigned(FAoConcluir) then
    FAoConcluir(FResultado);
end;

procedure TThreadVerificarAtualizacao.Execute;
begin
  FResultado := VerificarAtualizacaoSincrono(FVersaoAtual);
  if not Terminated then
    Synchronize(@NotificarNaUI);
end;

end.
