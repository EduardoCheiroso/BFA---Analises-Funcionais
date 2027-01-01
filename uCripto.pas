unit uCripto;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils;

const
  ACENC_MAGIC = 'ACENC001';
  ACENC_HEADER_SIZE = 68;
  ACENC_FLAGS_ARGON2ID_XCHACHA20 = 1;
  ACENC_OPSLIMIT_PADRAO = 2;
  ACENC_MEMLIMIT_PADRAO = 64 * 1024 * 1024; // 64 MiB

  SODIUM_KEYBYTES = 32;
  SODIUM_SALTBYTES = 16;
  SODIUM_NPUBBYTES = 24;
  SODIUM_ABYTES = 16;
  SODIUM_ALG_ARGON2ID13 = 2;

type
  ECriptoException = class(Exception);

function CriptoInicializar: Boolean;
function CriptoDisponivel: Boolean;
function CriptoNomeBiblioteca: string;
function EhDadosCriptografados(const Dados: TBytes): Boolean;
function CriptografarBytes(const PlainBytes: TBytes; const SenhaUTF8: UTF8String): TBytes;
function DescriptografarBytes(const EncBytes: TBytes; const SenhaUTF8: UTF8String): TBytes;

implementation

uses
  DynLibs, ctypes;

type
  TSodiumInitProc = function: cint; cdecl;
  TSodiumMemzeroProc = procedure(pnt: Pointer; len: csize_t); cdecl;
  TRandomBytesBufProc = procedure(buf: Pointer; size: csize_t); cdecl;
  TCryptoPwHashProc = function(
    out_: PByte;
    outlen: cuint64;
    passwd: PAnsiChar;
    passwdlen: cuint64;
    salt: PByte;
    opslimit: cuint64;
    memlimit: csize_t;
    alg: cint
  ): cint; cdecl;
  TCryptoAeadEncryptProc = function(
    c: PByte;
    clen_p: Pcuint64;
    m: PByte;
    mlen: cuint64;
    ad: PByte;
    adlen: cuint64;
    nsec: PByte;
    npub: PByte;
    k: PByte
  ): cint; cdecl;
  TCryptoAeadDecryptProc = function(
    m: PByte;
    mlen_p: Pcuint64;
    nsec: PByte;
    c: PByte;
    clen: cuint64;
    ad: PByte;
    adlen: cuint64;
    npub: PByte;
    k: PByte
  ): cint; cdecl;

var
  GLibHandle: TLibHandle = NilHandle;
  GLibLoaded: Boolean = False;
  GLibTried: Boolean = False;
  GLibName: string = '';

  p_sodium_init: TSodiumInitProc = nil;
  p_sodium_memzero: TSodiumMemzeroProc = nil;
  p_randombytes_buf: TRandomBytesBufProc = nil;
  p_crypto_pwhash: TCryptoPwHashProc = nil;
  p_aead_encrypt: TCryptoAeadEncryptProc = nil;
  p_aead_decrypt: TCryptoAeadDecryptProc = nil;

procedure EscreverUInt32LE(var Buf: TBytes; Offset: Integer; Valor: UInt32);
var
  V: UInt32;
begin
  V := NtoLE(Valor);
  Move(V, Buf[Offset], SizeOf(UInt32));
end;

procedure EscreverUInt64LE(var Buf: TBytes; Offset: Integer; Valor: UInt64);
var
  V: UInt64;
begin
  V := NtoLE(Valor);
  Move(V, Buf[Offset], SizeOf(UInt64));
end;

function LerUInt32LE(const Buf: TBytes; Offset: Integer): UInt32;
var
  V: UInt32;
begin
  V := 0;
  Move(Buf[Offset], V, SizeOf(UInt32));
  Result := LEtoN(V);
end;

function LerUInt64LE(const Buf: TBytes; Offset: Integer): UInt64;
var
  V: UInt64;
begin
  V := 0;
  Move(Buf[Offset], V, SizeOf(UInt64));
  Result := LEtoN(V);
end;

function TentarCarregarBiblioteca(const Nome: string): Boolean;
var
  H: TLibHandle;
begin
  Result := False;
  H := LoadLibrary(Nome);
  if H = NilHandle then Exit;

  p_sodium_init := TSodiumInitProc(GetProcedureAddress(H, 'sodium_init'));
  p_sodium_memzero := TSodiumMemzeroProc(GetProcedureAddress(H, 'sodium_memzero'));
  p_randombytes_buf := TRandomBytesBufProc(GetProcedureAddress(H, 'randombytes_buf'));
  p_crypto_pwhash := TCryptoPwHashProc(GetProcedureAddress(H, 'crypto_pwhash'));
  p_aead_encrypt := TCryptoAeadEncryptProc(GetProcedureAddress(H, 'crypto_aead_xchacha20poly1305_ietf_encrypt'));
  p_aead_decrypt := TCryptoAeadDecryptProc(GetProcedureAddress(H, 'crypto_aead_xchacha20poly1305_ietf_decrypt'));

  if Assigned(p_sodium_init) and
     Assigned(p_sodium_memzero) and
     Assigned(p_randombytes_buf) and
     Assigned(p_crypto_pwhash) and
     Assigned(p_aead_encrypt) and
     Assigned(p_aead_decrypt) then
  begin
    if p_sodium_init() >= 0 then
    begin
      GLibHandle := H;
      GLibName := Nome;
      GLibLoaded := True;
      Exit(True);
    end;
  end;

  p_sodium_init := nil;
  p_sodium_memzero := nil;
  p_randombytes_buf := nil;
  p_crypto_pwhash := nil;
  p_aead_encrypt := nil;
  p_aead_decrypt := nil;
  UnloadLibrary(H);
end;

function CriptoInicializar: Boolean;
const
  {$IFDEF WINDOWS}
  CANDIDATOS: array[0..0] of string = ('libsodium.dll');
  {$ELSE}
    {$IFDEF DARWIN}
    CANDIDATOS: array[0..2] of string = ('libsodium.dylib', 'libsodium.26.dylib', 'libsodium.23.dylib');
    {$ELSE}
    CANDIDATOS: array[0..2] of string = ('libsodium.so', 'libsodium.so.26', 'libsodium.so.23');
    {$ENDIF}
  {$ENDIF}
var
  I: Integer;
  AppDir: string;
begin
  if GLibTried then
    Exit(GLibLoaded);

  GLibTried := True;
  GLibLoaded := False;
  AppDir := ExtractFilePath(ParamStr(0));

  // Tenta primeiro no diretório do executável (modo portátil)
  for I := Low(CANDIDATOS) to High(CANDIDATOS) do
  begin
    if FileExists(AppDir + CANDIDATOS[I]) then
      if TentarCarregarBiblioteca(AppDir + CANDIDATOS[I]) then
        Exit(True);
  end;

  // Tenta no caminho padrão do sistema
  for I := Low(CANDIDATOS) to High(CANDIDATOS) do
  begin
    if TentarCarregarBiblioteca(CANDIDATOS[I]) then
      Exit(True);
  end;

  Result := False;
end;

function CriptoDisponivel: Boolean;
begin
  Result := CriptoInicializar;
end;

function CriptoNomeBiblioteca: string;
begin
  CriptoInicializar;
  Result := GLibName;
end;

function EhDadosCriptografados(const Dados: TBytes): Boolean;
var
  I: Integer;
begin
  Result := False;
  if Length(Dados) < ACENC_HEADER_SIZE then Exit;
  for I := 1 to Length(ACENC_MAGIC) do
    if Dados[I - 1] <> Ord(ACENC_MAGIC[I]) then
      Exit;
  Result := True;
end;

function CriptografarBytes(const PlainBytes: TBytes; const SenhaUTF8: UTF8String): TBytes;
var
  Header: TBytes;
  Salt: array[0..SODIUM_SALTBYTES - 1] of Byte;
  Nonce: array[0..SODIUM_NPUBBYTES - 1] of Byte;
  Key: array[0..SODIUM_KEYBYTES - 1] of Byte;
  PassBuf: TBytes;
  CipherLen: cuint64;
  PlainPtr: PByte;
  PassPtr: PAnsiChar;
  I: Integer;
begin
  if not CriptoInicializar then
    raise ECriptoException.Create('Biblioteca libsodium não encontrada. Não é possível criptografar o arquivo.');
  if Length(SenhaUTF8) = 0 then
    raise ECriptoException.Create('A senha não pode ser vazia para criptografia.');

  Result := nil;
  FillChar(Key[0], SizeOf(Key), 0);
  FillChar(Salt[0], SizeOf(Salt), 0);
  FillChar(Nonce[0], SizeOf(Nonce), 0);
  SetLength(PassBuf, Length(SenhaUTF8));
  Move(SenhaUTF8[1], PassBuf[0], Length(SenhaUTF8));

  try
    p_randombytes_buf(@Salt[0], SODIUM_SALTBYTES);
    p_randombytes_buf(@Nonce[0], SODIUM_NPUBBYTES);

    PassPtr := PAnsiChar(@PassBuf[0]);
    if p_crypto_pwhash(
      @Key[0],
      SODIUM_KEYBYTES,
      PassPtr,
      cuint64(Length(PassBuf)),
      @Salt[0],
      ACENC_OPSLIMIT_PADRAO,
      ACENC_MEMLIMIT_PADRAO,
      SODIUM_ALG_ARGON2ID13
    ) <> 0 then
      raise ECriptoException.Create('Falha na derivação de chave (Argon2id). Memória insuficiente.');

    // Monta cabeçalho de 68 bytes (autenticado integralmente como AAD)
    SetLength(Header, ACENC_HEADER_SIZE);
    for I := 1 to Length(ACENC_MAGIC) do
      Header[I - 1] := Ord(ACENC_MAGIC[I]);
    EscreverUInt32LE(Header, 8, ACENC_FLAGS_ARGON2ID_XCHACHA20);
    EscreverUInt64LE(Header, 12, ACENC_OPSLIMIT_PADRAO);
    EscreverUInt64LE(Header, 20, ACENC_MEMLIMIT_PADRAO);
    Move(Salt[0], Header[28], SODIUM_SALTBYTES);
    Move(Nonce[0], Header[44], SODIUM_NPUBBYTES);

    SetLength(Result, ACENC_HEADER_SIZE + Length(PlainBytes) + SODIUM_ABYTES);
    Move(Header[0], Result[0], ACENC_HEADER_SIZE);

    if Length(PlainBytes) > 0 then
      PlainPtr := @PlainBytes[0]
    else
      PlainPtr := nil;

    CipherLen := 0;
    if p_aead_encrypt(
      @Result[ACENC_HEADER_SIZE],
      @CipherLen,
      PlainPtr,
      cuint64(Length(PlainBytes)),
      @Header[0],
      ACENC_HEADER_SIZE,
      nil,
      @Nonce[0],
      @Key[0]
    ) <> 0 then
      raise ECriptoException.Create('Falha ao criptografar dados (XChaCha20-Poly1305).');

    SetLength(Result, ACENC_HEADER_SIZE + Integer(CipherLen));
  finally
    p_sodium_memzero(@Key[0], SizeOf(Key));
    if Length(PassBuf) > 0 then
      p_sodium_memzero(@PassBuf[0], Length(PassBuf));
  end;
end;

function DescriptografarBytes(const EncBytes: TBytes; const SenhaUTF8: UTF8String): TBytes;
var
  Flags: UInt32;
  OpsLimit, MemLimit: UInt64;
  Salt: array[0..SODIUM_SALTBYTES - 1] of Byte;
  Nonce: array[0..SODIUM_NPUBBYTES - 1] of Byte;
  Key: array[0..SODIUM_KEYBYTES - 1] of Byte;
  PassBuf: TBytes;
  CipherLen: Integer;
  PlainLen: cuint64;
  PlainPtr: PByte;
  PassPtr: PAnsiChar;
begin
  if not CriptoInicializar then
    raise ECriptoException.Create('Biblioteca libsodium não encontrada. Instale libsodium para abrir arquivos criptografados.');
  if not EhDadosCriptografados(EncBytes) then
    raise ECriptoException.Create('Cabeçalho de arquivo criptografado inválido.');
  if Length(EncBytes) < ACENC_HEADER_SIZE + SODIUM_ABYTES then
    raise ECriptoException.Create('Arquivo criptografado truncado ou corrompido.');
  if Length(SenhaUTF8) = 0 then
    raise ECriptoException.Create('Senha necessária para abrir este arquivo.');

  Flags := LerUInt32LE(EncBytes, 8);
  if Flags <> ACENC_FLAGS_ARGON2ID_XCHACHA20 then
    raise ECriptoException.CreateFmt('Algoritmo/versão criptográfica não suportada (flags=%u).', [Flags]);

  OpsLimit := LerUInt64LE(EncBytes, 12);
  MemLimit := LerUInt64LE(EncBytes, 20);
  if (OpsLimit < 1) or (MemLimit < 8192) or (MemLimit > UInt64(1024) * 1024 * 1024) then
    raise ECriptoException.Create('Parâmetros Argon2id do cabeçalho fora dos limites seguros.');

  Move(EncBytes[28], Salt[0], SODIUM_SALTBYTES);
  Move(EncBytes[44], Nonce[0], SODIUM_NPUBBYTES);

  Result := nil;
  FillChar(Key[0], SizeOf(Key), 0);
  SetLength(PassBuf, Length(SenhaUTF8));
  Move(SenhaUTF8[1], PassBuf[0], Length(SenhaUTF8));

  try
    PassPtr := PAnsiChar(@PassBuf[0]);
    if p_crypto_pwhash(
      @Key[0],
      SODIUM_KEYBYTES,
      PassPtr,
      cuint64(Length(PassBuf)),
      @Salt[0],
      cuint64(OpsLimit),
      csize_t(MemLimit),
      SODIUM_ALG_ARGON2ID13
    ) <> 0 then
      raise ECriptoException.Create('Falha na derivação da chave Argon2id.');

    CipherLen := Length(EncBytes) - ACENC_HEADER_SIZE;
    SetLength(Result, CipherLen - SODIUM_ABYTES);
    if Length(Result) > 0 then
      PlainPtr := @Result[0]
    else
      PlainPtr := nil;

    PlainLen := 0;
    if p_aead_decrypt(
      PlainPtr,
      @PlainLen,
      nil,
      @EncBytes[ACENC_HEADER_SIZE],
      cuint64(CipherLen),
      @EncBytes[0],
      ACENC_HEADER_SIZE,
      @Nonce[0],
      @Key[0]
    ) <> 0 then
      raise ECriptoException.Create('Senha incorreta ou arquivo adulterado/corrompido.');

    SetLength(Result, Integer(PlainLen));
  finally
    p_sodium_memzero(@Key[0], SizeOf(Key));
    if Length(PassBuf) > 0 then
      p_sodium_memzero(@PassBuf[0], Length(PassBuf));
  end;
end;

finalization
  if GLibHandle <> NilHandle then
  begin
    UnloadLibrary(GLibHandle);
    GLibHandle := NilHandle;
  end;

end.
