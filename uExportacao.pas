unit uExportacao;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils, uModelo;

procedure ExportarCSV(Caso: TCaso; const Caminho: string);
procedure ExportarSVG(Caso: TCaso; const Caminho: string; TemaEscuro: Boolean = False;
  ModoSolto: Boolean = False);
procedure ExportarPNG(Caso: TCaso; const Caminho: string; Escala: Integer = 2;
  TemaEscuro: Boolean = False; FundoTransparente: Boolean = True; ModoSolto: Boolean = False);
procedure ExportarJPG(Caso: TCaso; const Caminho: string; Escala: Integer = 2;
  TemaEscuro: Boolean = False; ModoSolto: Boolean = False);
procedure ExportarPDF(Caso: TCaso; const Caminho: string);
procedure ExportarMarkdown(Caso: TCaso; const Caminho: string);
procedure ExportarDOCX(Caso: TCaso; const Caminho: string);

procedure ExportarOrganogramaSVG(Caso: TCaso; const Caminho: string; TemaEscuro: Boolean = False);
procedure ExportarOrganogramaPNG(Caso: TCaso; const Caminho: string; Escala: Integer = 2;
  TemaEscuro: Boolean = False);
procedure ExportarOrganogramaJPG(Caso: TCaso; const Caminho: string; Escala: Integer = 2;
  TemaEscuro: Boolean = False);

procedure ExportarQuadroLivreSVG(Caso: TCaso; const Caminho: string; TemaEscuro: Boolean = False);
procedure ExportarQuadroLivrePNG(Caso: TCaso; const Caminho: string; Escala: Integer = 2;
  TemaEscuro: Boolean = False; FundoTransparente: Boolean = False; FundoBranco: Boolean = False);
procedure ExportarQuadroLivreJPG(Caso: TCaso; const Caminho: string; Escala: Integer = 2;
  TemaEscuro: Boolean = False; FundoBranco: Boolean = False);
procedure ExportarQuadroLivrePDF(Caso: TCaso; const Caminho: string; TemaEscuro: Boolean = False;
  const Titulo: string = '');

implementation

uses
  Graphics, Math, StrUtils,
  IntfGraphics, GraphType, FPImage, FPReadPNG, FPWritePNG, FPWriteJPEG,
  fpPDF, Zipper,
  uAnalises, uGrafoCanvas, uQuadroLivreCanvas;

const
  AVISO_OBM_EXPORTACAO =
    'Aviso OBM (OBSERVAR → INTERVIR → OBSERVAR): as seções organizacionais abaixo organizam dados observacionais e hipóteses de trabalho; não constituem diagnóstico nem prova experimental.';

function CasoTemDadosOBM(Caso: TCaso): Boolean;
begin
  Result := (Caso <> nil) and
    ((Caso.QueixasOBM.Count > 0) or (Caso.Pinpoints.Count > 0) or (Caso.IntervencoesOBM.Count > 0));
end;

function NomePinpointPorId(Caso: TCaso; const PinpointId: string): string;
var
  P: TPinpoint;
begin
  if (Caso = nil) or (Trim(PinpointId) = '') then Exit('—');
  P := Caso.BuscarPinpointPorId(PinpointId);
  if P <> nil then
    Result := P.Descricao
  else
    Result := PinpointId;
end;

function EscaparCSV(const S: string): string;
var
  PrecisaAspas: Boolean;
begin
  PrecisaAspas := (Pos(';', S) > 0) or (Pos('"', S) > 0) or
                  (Pos(#10, S) > 0) or (Pos(#13, S) > 0);
  if PrecisaAspas then
    Result := '"' + StringReplace(S, '"', '""', [rfReplaceAll]) + '"'
  else
    Result := S;
end;

function EscaparXML(const S: string): string;
begin
  Result := S;
  Result := StringReplace(Result, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
  Result := StringReplace(Result, '''', '&apos;', [rfReplaceAll]);
end;

function EscaparSVGComSobrescrito(const S: string): string;
begin
  Result := EscaparXML(S);
  Result := StringReplace(Result, 'Sᴿ⁺', 'S<tspan dy="-3.5" font-size="75%">R+</tspan><tspan dy="3.5">&#8203;</tspan>', [rfReplaceAll]);
  Result := StringReplace(Result, 'Sᴿ⁻', 'S<tspan dy="-3.5" font-size="75%">R-</tspan><tspan dy="3.5">&#8203;</tspan>', [rfReplaceAll]);
  Result := StringReplace(Result, 'Sᴾ⁺', 'S<tspan dy="-3.5" font-size="75%">P+</tspan><tspan dy="3.5">&#8203;</tspan>', [rfReplaceAll]);
  Result := StringReplace(Result, 'Sᴾ⁻', 'S<tspan dy="-3.5" font-size="75%">P-</tspan><tspan dy="3.5">&#8203;</tspan>', [rfReplaceAll]);
  Result := StringReplace(Result, 'S^Δ', 'S<tspan dy="-3.5" font-size="75%">&#916;</tspan><tspan dy="3.5">&#8203;</tspan>', [rfReplaceAll]);
  Result := StringReplace(Result, 'Sᴰ',  'S<tspan dy="-3.5" font-size="75%">D</tspan><tspan dy="3.5">&#8203;</tspan>', [rfReplaceAll]);
end;

function FormatarLigacoes(Caso: TCaso; L: TLinha): string;
var
  I: Integer;
  Dest: TLinha;
begin
  Result := '';
  for I := 0 to L.LigaSeA.Count - 1 do
  begin
    Dest := Caso.BuscarLinhaPorId(L.LigaSeA[I]);
    if Dest <> nil then
    begin
      if Result <> '' then Result := Result + ', ';
      Result := Result + '#' + IntToStr(Dest.NumeroCurto);
    end;
  end;
end;

procedure SalvarTextoUTF8(const Caminho: string; const Conteudo: UTF8String; ComBOM: Boolean);
var
  FS: TFileStream;
  BOM: array[0..2] of Byte;
begin
  FS := TFileStream.Create(Caminho, fmCreate);
  try
    if ComBOM then
    begin
      BOM[0] := $EF;
      BOM[1] := $BB;
      BOM[2] := $BF;
      FS.WriteBuffer(BOM[0], 3);
    end;
    if Length(Conteudo) > 0 then
      FS.WriteBuffer(Conteudo[1], Length(Conteudo));
  finally
    FS.Free;
  end;
end;

procedure ExportarCSV(Caso: TCaso; const Caminho: string);
var
  SL: TStringList;
  I: Integer;
  L: TLinha;
  Comp: TComportamento;
  NomeComp: string;
begin
  if Caso = nil then
    raise Exception.Create('Nenhum caso ativo para exportar.');

  SL := TStringList.Create;
  try
    SL.Add('#;Data;Fase;Comportamento;Antecedente;Resposta;Consequência;Função;Operação Motivadora;Contagem;Liga-se a;Observações');
    for I := 0 to Caso.Linhas.Count - 1 do
    begin
      L := Caso.Linhas[I];
      Comp := Caso.BuscarComportamentoPorId(L.ComportamentoId);
      if Comp <> nil then NomeComp := Comp.Nome else NomeComp := '';

      SL.Add(
        EscaparCSV('#' + IntToStr(L.NumeroCurto)) + ';' +
        EscaparCSV(L.Data) + ';' +
        EscaparCSV(L.Fase) + ';' +
        EscaparCSV(NomeComp) + ';' +
        EscaparCSV(L.Antecedente) + ';' +
        EscaparCSV(L.Resposta) + ';' +
        EscaparCSV(L.Consequencia) + ';' +
        EscaparCSV(L.Funcao) + ';' +
        EscaparCSV(L.OperacaoMotivadora) + ';' +
        IntToStr(L.Contagem) + ';' +
        EscaparCSV(FormatarLigacoes(Caso, L)) + ';' +
        EscaparCSV(L.Observacoes)
      );
    end;
    SalvarTextoUTF8(Caminho, UTF8String(SL.Text), True);
  finally
    SL.Free;
  end;
end;

function QuebrarLinhasSimples(const Texto: string; MaxChars, MaxLinhas: Integer): TStringList;
var
  Palavras: TStringList;
  I: Integer;
  Linha, Palavra, Teste: string;
begin
  Result := TStringList.Create;
  if Trim(Texto) = '' then
  begin
    Result.Add('—');
    Exit;
  end;

  Palavras := TStringList.Create;
  try
    Palavras.Delimiter := ' ';
    Palavras.StrictDelimiter := True;
    Palavras.DelimitedText := StringReplace(Trim(Texto), LineEnding, ' ', [rfReplaceAll]);
    Linha := '';
    for I := 0 to Palavras.Count - 1 do
    begin
      Palavra := Palavras[I];
      if Palavra = '' then Continue;
      if Linha = '' then Teste := Palavra else Teste := Linha + ' ' + Palavra;
      if Length(Teste) <= MaxChars then
        Linha := Teste
      else
      begin
        if Result.Count = MaxLinhas - 1 then
        begin
          if Linha <> '' then
            Result.Add(CortarUTF8Seguro(Linha, Max(4, MaxChars - 1)) + '…')
          else
            Result.Add(CortarUTF8Seguro(Palavra, Max(4, MaxChars - 1)) + '…');
          Exit;
        end;
        if Linha <> '' then
        begin
          Result.Add(Linha);
          Linha := CortarUTF8Seguro(Palavra, MaxChars);
        end
        else
        begin
          Result.Add(CortarUTF8Seguro(Palavra, Max(4, MaxChars - 1)) + '…');
          Linha := '';
        end;
      end;
    end;
    if Linha <> '' then
      Result.Add(CortarUTF8Seguro(Linha, MaxChars));
  finally
    Palavras.Free;
  end;
end;

procedure ExportarSVG(Caso: TCaso; const Caminho: string; TemaEscuro: Boolean; ModoSolto: Boolean);
var
  SL, LinhasWrap: TStringList;
  MinX, MinY, MaxX, MaxY, W, H, Margem: Double;
  FS: TFormatSettings;
  I, J, K: Integer;
  L, Dest: TLinha;
  P1, P2, PA, PR, PC: TPosicaoNo;
  Comp: TComportamento;
  CorFundo, CorCard, CorBorda, CorTexto, CorTextoSec, CorAresta: string;
  CorHeader, CorHeaderTxt, CorBadgeHex: string;
  X1, Y1, YCur: Double;
  Titulo, Rodape: string;

  procedure AdicionarSetaRotaSVG(Orig, Dest: TLinha; const CorPadraoHex: string);
  var
    Pts: TPontosWorld;
    LV: TLigacaoVisual;
    CorSeta, Rot, PtsStr: string;
    Esp, IdxP, PrevIdx: Integer;
    PX, PY, EndX, EndY, PrevX, PrevY, Ang, TamSeta: Double;
    Ax1, Ay1, Ax2, Ay2, MidX, MidY, LW: Double;
    TotalLen, AcumLen, SegLen, F: Double;
  begin
    CalcularPontosRotaSeta(Caso, Orig, Dest.Id, ModoSolto, False, Pts);
    if Length(Pts) < 2 then Exit;

    LV := Orig.BuscarLigacaoVisual(Dest.Id);
    if (LV <> nil) and (Trim(LV.CorHex) <> '') then
      CorSeta := Trim(LV.CorHex)
    else
      CorSeta := CorPadraoHex;
    if (LV <> nil) and (LV.Espessura > 0) then
      Esp := LV.Espessura
    else
      Esp := 2;

    PtsStr := '';
    TotalLen := 0.0;
    for IdxP := 0 to High(Pts) do
    begin
      PX := Pts[IdxP].X - MinX + Margem;
      PY := Pts[IdxP].Y - MinY + Margem;
      if PtsStr <> '' then PtsStr := PtsStr + ' ';
      PtsStr := PtsStr + Format('%.1f,%.1f', [PX, PY], FS);
      if IdxP > 0 then
        TotalLen := TotalLen + Sqrt(Sqr(Pts[IdxP].X - Pts[IdxP - 1].X) + Sqr(Pts[IdxP].Y - Pts[IdxP - 1].Y));
    end;

    SL.Add(Format('  <polyline points="%s" fill="none" stroke="%s" stroke-width="%d" stroke-linejoin="round" stroke-linecap="round"/>',
      [PtsStr, EscaparXML(CorSeta), Esp], FS));

    PrevIdx := Length(Pts) - 2;
    while (PrevIdx > 0) and
          (Abs(Pts[High(Pts)].X - Pts[PrevIdx].X) + Abs(Pts[High(Pts)].Y - Pts[PrevIdx].Y) < 2.0) do
      Dec(PrevIdx);
    EndX := Pts[High(Pts)].X - MinX + Margem;
    EndY := Pts[High(Pts)].Y - MinY + Margem;
    PrevX := Pts[PrevIdx].X - MinX + Margem;
    PrevY := Pts[PrevIdx].Y - MinY + Margem;
    Ang := ArcTan2(EndY - PrevY, EndX - PrevX);
    TamSeta := 10.5;
    Ax1 := EndX - TamSeta * Cos(Ang - 0.42);
    Ay1 := EndY - TamSeta * Sin(Ang - 0.42);
    Ax2 := EndX - TamSeta * Cos(Ang + 0.42);
    Ay2 := EndY - TamSeta * Sin(Ang + 0.42);
    SL.Add(Format('  <polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="%s"/>',
      [EndX, EndY, Ax1, Ay1, Ax2, Ay2, EscaparXML(CorSeta)], FS));

    if LV <> nil then Rot := Trim(LV.Rotulo) else Rot := '';
    if (Rot <> '') and (TotalLen > 1.0) then
    begin
      AcumLen := 0.0;
      MidX := EndX;
      MidY := EndY;
      for IdxP := 0 to Length(Pts) - 2 do
      begin
        SegLen := Sqrt(Sqr(Pts[IdxP + 1].X - Pts[IdxP].X) + Sqr(Pts[IdxP + 1].Y - Pts[IdxP].Y));
        if AcumLen + SegLen >= TotalLen * 0.5 then
        begin
          if SegLen > 1e-3 then F := (TotalLen * 0.5 - AcumLen) / SegLen else F := 0.5;
          MidX := (Pts[IdxP].X + (Pts[IdxP + 1].X - Pts[IdxP].X) * F) - MinX + Margem;
          MidY := (Pts[IdxP].Y + (Pts[IdxP + 1].Y - Pts[IdxP].Y) * F) - MinY + Margem;
          Break;
        end;
        AcumLen := AcumLen + SegLen;
      end;
      LW := Max(36.0, Length(Rot) * 6.5 + 14.0);
      SL.Add(Format('  <rect x="%.1f" y="%.1f" width="%.1f" height="18" rx="4" fill="%s" stroke="%s" stroke-width="1"/>',
        [MidX - LW * 0.5, MidY - 9.0, LW, CorCard, EscaparXML(CorSeta)], FS));
      SL.Add(Format('  <text x="%.1f" y="%.1f" text-anchor="middle" font-family="Sans-serif" font-size="10" font-weight="bold" fill="%s">%s</text>',
        [MidX, MidY + 3.5, CorTexto, EscaparXML(Rot)], FS));
    end;
  end;

  procedure AdicionarCurvaSVG(PosOrig, PosDest: TPosicaoNo; const CorHexSeta: string);
  var
    SX, SY, EX, EY, C1X, C1Y, C2X, C2Y, DX, DY, DistCtrl: Double;
  begin
    SX := (PosOrig.X - MinX + Margem) + PosOrig.Largura;
    SY := (PosOrig.Y - MinY + Margem) + PosOrig.Altura * 0.5;
    EX := (PosDest.X - MinX + Margem);
    EY := (PosDest.Y - MinY + Margem) + PosDest.Altura * 0.5;

    if EX >= SX - PosOrig.Largura * 0.65 then
    begin
      DX := Abs(EX - SX);
      DistCtrl := Max(36.0, DX * 0.45);
      C1X := SX + DistCtrl; C1Y := SY;
      C2X := EX - DistCtrl; C2Y := EY;
    end
    else
    begin
      DY := EY - SY;
      if Abs(DY) < 60 then DY := 90;
      C1X := SX + 85; C1Y := SY + Sign(DY) * 80;
      C2X := EX - 85; C2Y := EY - Sign(DY) * 80;
    end;

    SL.Add(Format(
      '  <path d="M %.1f %.1f C %.1f %.1f, %.1f %.1f, %.1f %.1f" fill="none" stroke="%s" stroke-width="2" marker-end="url(#arrow)"/>',
      [SX, SY, C1X, C1Y, C2X, C2Y, EX, EY, CorHexSeta], FS
    ));
  end;

  procedure AdicionarBlocoSoltoSVG(PosB: TPosicaoNo; const Rotulo, Conteudo, RodapeTxt, CorHdr: string; ComFunc: Boolean);
  var
    BX, BY, YC: Double;
    HdrTxt: string;
    WrapB: TStringList;
    IdxW: Integer;
  begin
    BX := PosB.X - MinX + Margem;
    BY := PosB.Y - MinY + Margem;
    HdrTxt := CorParaHex(CorTextoContraste(HexParaCor(CorHdr)));

    SL.Add(Format('  <g transform="translate(%.1f, %.1f)">', [BX, BY], FS));
    SL.Add(Format('    <rect x="0" y="0" width="%.1f" height="%.1f" rx="8" ry="8" fill="%s" stroke="%s" stroke-width="1.4"/>',
      [PosB.Largura, PosB.Altura, CorCard, CorBorda], FS));
    SL.Add(Format('    <rect x="0" y="0" width="%.1f" height="24" rx="8" ry="8" fill="%s"/>',
      [PosB.Largura, CorHdr], FS));
    SL.Add(Format('    <rect x="0" y="16" width="%.1f" height="8" fill="%s"/>',
      [PosB.Largura, CorHdr], FS));
    SL.Add(Format('    <text x="10" y="16" font-family="Sans-serif" font-size="11" font-weight="bold" fill="%s">%s</text>',
      [HdrTxt, EscaparXML(Format('#%d • %s', [L.NumeroCurto, Rotulo]))]));

    if ComFunc and (Trim(L.Funcao) <> '') then
    begin
      CorBadgeHex := CorParaHex(CorBadgeFuncao(L.Funcao, TemaEscuro));
      SL.Add(Format('    <rect x="%.1f" y="4" width="48" height="16" rx="4" fill="%s" stroke="%s" stroke-width="0.7"/>',
        [PosB.Largura - 54.0, CorBadgeHex, HdrTxt], FS));
      SL.Add(Format('    <text x="%.1f" y="15" text-anchor="middle" font-family="Sans-serif" font-size="9.5" font-weight="bold" fill="#FFFFFF">%s</text>',
        [PosB.Largura - 30.0, EscaparSVGComSobrescrito(CortarUTF8Seguro(Trim(L.Funcao), 12))], FS));
    end;

    YC := 40.0;
    WrapB := QuebrarLinhasSimples(CortarUTF8Seguro(Conteudo, 420), 28, 3);
    try
      for IdxW := 0 to WrapB.Count - 1 do
      begin
        SL.Add(Format('    <text x="10" y="%.1f" font-family="Sans-serif" font-size="10.5" fill="%s">%s</text>',
          [YC, CorTexto, EscaparSVGComSobrescrito(WrapB[IdxW])], FS));
        YC := YC + 14.0;
      end;
    finally
      WrapB.Free;
    end;

    if RodapeTxt <> '' then
      SL.Add(Format('    <text x="10" y="%.1f" font-family="Sans-serif" font-size="9" fill="%s">%s</text>',
        [PosB.Altura - 8.0, CorTextoSec, EscaparXML(RodapeTxt)], FS));

    SL.Add('  </g>');
  end;

begin
  if Caso = nil then
    raise Exception.Create('Nenhum caso ativo para exportar.');

  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';

  CalcularLimitesGrafo(Caso, MinX, MinY, MaxX, MaxY, ModoSolto);
  Margem := 45.0;
  W := Max(400.0, (MaxX - MinX) + 2 * Margem);
  H := Max(260.0, (MaxY - MinY) + 2 * Margem);

  if TemaEscuro then
  begin
    CorFundo := '#16191E';
    CorCard := '#242A32';
    CorBorda := '#38414D';
    CorTexto := '#EDF2F7';
    CorTextoSec := '#9AA7B4';
    CorAresta := '#737F8C';
  end
  else
  begin
    CorFundo := '#F5F7FA';
    CorCard := '#FFFFFF';
    CorBorda := '#CED8E2';
    CorTexto := '#1A202C';
    CorTextoSec := '#5A6877';
    CorAresta := '#7E8B98';
  end;

  SL := TStringList.Create;
  try
    SL.Add('<?xml version="1.0" encoding="UTF-8"?>');
    SL.Add(Format('<svg xmlns="http://www.w3.org/2000/svg" width="%.0f" height="%.0f" viewBox="0 0 %.1f %.1f">',
      [W, H, W, H], FS));
    SL.Add('  <defs>');
    SL.Add(Format('    <marker id="arrow" markerWidth="10" markerHeight="10" refX="9" refY="3.5" orient="auto" markerUnits="strokeWidth"><path d="M0,0 L0,7 L9,3.5 z" fill="%s"/></marker>',
      [CorAresta]));
    SL.Add('  </defs>');
    SL.Add(Format('  <rect width="100%%" height="100%%" fill="%s"/>', [CorFundo]));

    // Arestas (internas no modo Solto + liga-se a na camada 'tras')
    for I := 0 to Caso.Linhas.Count - 1 do
    begin
      L := Caso.Linhas[I];
      if LinhaEstaSoltaNoModo(Caso, L.Id, ModoSolto) then
      begin
        PA := Caso.ObterOuCriarPosicaoBlocoSolto(L.Id, 'A');
        PR := Caso.ObterOuCriarPosicaoBlocoSolto(L.Id, 'R');
        PC := Caso.ObterOuCriarPosicaoBlocoSolto(L.Id, 'C');
        AdicionarCurvaSVG(PA, PR, CorAresta);
        AdicionarCurvaSVG(PR, PC, CorAresta);
      end;

      for J := 0 to L.LigaSeA.Count - 1 do
      begin
        Dest := Caso.BuscarLinhaPorId(L.LigaSeA[J]);
        if Dest = nil then Continue;
        if (L.BuscarLigacaoVisual(Dest.Id) <> nil) and
           (LowerCase(Trim(L.BuscarLigacaoVisual(Dest.Id).ZOrdem)) = 'frente') then
          Continue;
        AdicionarSetaRotaSVG(L, Dest, CorAresta);
      end;
    end;

    // Nós (Cartões ou Blocos Soltos)
    for I := 0 to Caso.Linhas.Count - 1 do
    begin
      L := Caso.Linhas[I];
      Comp := Caso.BuscarComportamentoPorId(L.ComportamentoId);
      if Comp <> nil then
      begin
        CorHeader := Comp.CorHex;
        Titulo := Format('#%d  %s', [L.NumeroCurto, Comp.Nome]);
      end
      else
      begin
        CorHeader := '#707E8C';
        Titulo := Format('#%d  Contingência', [L.NumeroCurto]);
      end;

      if LinhaEstaSoltaNoModo(Caso, L.Id, ModoSolto) then
      begin
        PA := Caso.ObterOuCriarPosicaoBlocoSolto(L.Id, 'A');
        PR := Caso.ObterOuCriarPosicaoBlocoSolto(L.Id, 'R');
        PC := Caso.ObterOuCriarPosicaoBlocoSolto(L.Id, 'C');
        AdicionarBlocoSoltoSVG(PA, 'Antecedente', L.Antecedente, Trim(L.Fase), CorHeader, False);
        AdicionarBlocoSoltoSVG(PR, 'Resposta', L.Resposta, IfThen(Comp <> nil, CortarUTF8Seguro(Comp.Nome, 26), ''), CorHeader, False);
        AdicionarBlocoSoltoSVG(PC, 'Consequência', L.Consequencia, Trim(L.Data), CorHeader, True);
        Continue;
      end;

      P1 := Caso.ObterOuCriarPosicao(L.Id);
      X1 := P1.X - MinX + Margem;
      Y1 := P1.Y - MinY + Margem;
      CorHeaderTxt := CorParaHex(CorTextoContraste(HexParaCor(CorHeader)));

      SL.Add(Format('  <g transform="translate(%.1f, %.1f)">', [X1, Y1], FS));
      SL.Add(Format('    <rect x="0" y="0" width="%.1f" height="%.1f" rx="8" ry="8" fill="%s" stroke="%s" stroke-width="1.5"/>',
        [P1.Largura, P1.Altura, CorCard, CorBorda], FS));
      SL.Add(Format('    <rect x="0" y="0" width="%.1f" height="28" rx="8" ry="8" fill="%s"/>',
        [P1.Largura, CorHeader], FS));
      SL.Add(Format('    <rect x="0" y="18" width="%.1f" height="10" fill="%s"/>',
        [P1.Largura, CorHeader], FS));
      SL.Add(Format('    <text x="10" y="19" font-family="Sans-serif" font-size="12" font-weight="bold" fill="%s">%s</text>',
        [CorHeaderTxt, EscaparXML(CortarUTF8Seguro(Titulo, 34))]));

      if Trim(L.Funcao) <> '' then
      begin
        CorBadgeHex := CorParaHex(CorBadgeFuncao(L.Funcao, TemaEscuro));
        SL.Add(Format('    <rect x="%.1f" y="5" width="52" height="18" rx="5" fill="%s" stroke="%s" stroke-width="0.8"/>',
          [P1.Largura - 60.0, CorBadgeHex, CorHeaderTxt], FS));
        SL.Add(Format('    <text x="%.1f" y="18" text-anchor="middle" font-family="Sans-serif" font-size="10" font-weight="bold" fill="#FFFFFF">%s</text>',
          [P1.Largura - 34.0, EscaparSVGComSobrescrito(CortarUTF8Seguro(Trim(L.Funcao), 12))], FS));
      end;

      YCur := 45.0;
      LinhasWrap := QuebrarLinhasSimples('A: ' + CortarUTF8Seguro(L.Antecedente, 420), 36, 2);
      try
        for K := 0 to LinhasWrap.Count - 1 do
        begin
          SL.Add(Format('    <text x="10" y="%.1f" font-family="Sans-serif" font-size="11" fill="%s">%s</text>',
            [YCur, CorTexto, EscaparSVGComSobrescrito(LinhasWrap[K])], FS));
          YCur := YCur + 14.0;
        end;
      finally
        LinhasWrap.Free;
      end;

      YCur := Max(YCur + 4.0, 79.0);
      LinhasWrap := QuebrarLinhasSimples('R: ' + CortarUTF8Seguro(L.Resposta, 420), 36, 2);
      try
        for K := 0 to LinhasWrap.Count - 1 do
        begin
          SL.Add(Format('    <text x="10" y="%.1f" font-family="Sans-serif" font-size="11" fill="%s">%s</text>',
            [YCur, CorTexto, EscaparSVGComSobrescrito(LinhasWrap[K])], FS));
          YCur := YCur + 14.0;
        end;
      finally
        LinhasWrap.Free;
      end;

      YCur := Max(YCur + 4.0, 113.0);
      LinhasWrap := QuebrarLinhasSimples('C: ' + CortarUTF8Seguro(L.Consequencia, 420), 36, 2);
      try
        for K := 0 to LinhasWrap.Count - 1 do
        begin
          SL.Add(Format('    <text x="10" y="%.1f" font-family="Sans-serif" font-size="11" fill="%s">%s</text>',
            [YCur, CorTexto, EscaparSVGComSobrescrito(LinhasWrap[K])], FS));
          YCur := YCur + 14.0;
        end;
      finally
        LinhasWrap.Free;
      end;

      Rodape := Trim(L.Fase);
      if Trim(L.Data) <> '' then
      begin
        if Rodape <> '' then Rodape := Rodape + ' • ';
        Rodape := Rodape + Trim(L.Data);
      end;
      SL.Add(Format('    <text x="10" y="%.1f" font-family="Sans-serif" font-size="9.5" fill="%s">%s</text>',
        [P1.Altura - 8.0, CorTextoSec, EscaparXML(Rodape)], FS));
      SL.Add('  </g>');
    end;

    // Arestas trazidas para frente
    for I := 0 to Caso.Linhas.Count - 1 do
    begin
      L := Caso.Linhas[I];
      for J := 0 to L.LigaSeA.Count - 1 do
      begin
        Dest := Caso.BuscarLinhaPorId(L.LigaSeA[J]);
        if Dest = nil then Continue;
        if (L.BuscarLigacaoVisual(Dest.Id) <> nil) and
           (LowerCase(Trim(L.BuscarLigacaoVisual(Dest.Id).ZOrdem)) = 'frente') then
          AdicionarSetaRotaSVG(L, Dest, CorAresta);
      end;
    end;

    SL.Add('</svg>');
    SalvarTextoUTF8(Caminho, UTF8String(SL.Text), False);
  finally
    SL.Free;
  end;
end;

procedure ExportarPNG(Caso: TCaso; const Caminho: string; Escala: Integer;
  TemaEscuro: Boolean; FundoTransparente: Boolean; ModoSolto: Boolean);
const
  CHROMA_R = $FE;
  CHROMA_G = $01;
  CHROMA_B = $FE;
  MAX_DIM_RASTER = 8192.0;
var
  Esc: Integer;
  MinX, MinY, MaxX, MaxY, Margem, BaseW, BaseH, EscReal: Double;
  W, H, X, Y: Integer;
  Bmp: TBitmap;
  SrcImg, OutImg: TLazIntfImage;
  RawDesc: TRawImageDescription;
  WriterPNG: TFPWriterPNG;
  CorPx: TFPColor;
  ChromaColor: TColor;
begin
  if Caso = nil then
    raise Exception.Create('Nenhum caso ativo para exportar.');

  Esc := EnsureRange(Escala, 1, 4);
  CalcularLimitesGrafo(Caso, MinX, MinY, MaxX, MaxY, ModoSolto);
  Margem := 40.0;
  BaseW := Max(320.0, (MaxX - MinX) + 2 * Margem);
  BaseH := Max(220.0, (MaxY - MinY) + 2 * Margem);
  EscReal := Min(Double(Esc), Min(MAX_DIM_RASTER / BaseW, MAX_DIM_RASTER / BaseH));
  if EscReal < 0.15 then EscReal := 0.15;

  W := Max(320, Round(BaseW * EscReal));
  H := Max(220, Round(BaseH * EscReal));

  ChromaColor := RGBToColor(CHROMA_R, CHROMA_G, CHROMA_B);

  Bmp := TBitmap.Create;
  SrcImg := nil;
  OutImg := nil;
  WriterPNG := nil;
  try
    Bmp.SetSize(W, H);

    if FundoTransparente then
    begin
      Bmp.Canvas.Brush.Style := bsSolid;
      Bmp.Canvas.Brush.Color := ChromaColor;
      Bmp.Canvas.FillRect(0, 0, W, H);
    end;

    RenderizarGrafoEmCanvas(
      Bmp.Canvas, Caso,
      (-MinX + Margem) * EscReal,
      (-MinY + Margem) * EscReal,
      EscReal,
      TemaEscuro,
      not FundoTransparente,
      W, H,
      '', '', '', '', '', '', '',
      ModoSolto, False, 10
    );

    SrcImg := Bmp.CreateIntfImage;

    RawDesc.Init_BPP32_B8G8R8A8_BIO_TTB(W, H);
    OutImg := TLazIntfImage.Create(W, H);
    OutImg.DataDescription := RawDesc;
    OutImg.CreateData;

    for Y := 0 to H - 1 do
    begin
      for X := 0 to W - 1 do
      begin
        CorPx := SrcImg.Colors[X, Y];
        if FundoTransparente and
           (Abs(Integer(CorPx.red shr 8) - CHROMA_R) <= 2) and
           (Abs(Integer(CorPx.green shr 8) - CHROMA_G) <= 2) and
           (Abs(Integer(CorPx.blue shr 8) - CHROMA_B) <= 2) then
        begin
          CorPx.red := 0;
          CorPx.green := 0;
          CorPx.blue := 0;
          CorPx.alpha := 0;
        end
        else
          CorPx.alpha := $FFFF;
        OutImg.Colors[X, Y] := CorPx;
      end;
    end;

    WriterPNG := TFPWriterPNG.Create;
    WriterPNG.UseAlpha := True;
    OutImg.SaveToFile(Caminho, WriterPNG);
  finally
    WriterPNG.Free;
    OutImg.Free;
    SrcImg.Free;
    Bmp.Free;
  end;
end;

procedure ExportarJPG(Caso: TCaso; const Caminho: string; Escala: Integer;
  TemaEscuro: Boolean; ModoSolto: Boolean);
const
  MAX_DIM_RASTER = 8192.0;
var
  Esc: Integer;
  MinX, MinY, MaxX, MaxY, Margem, BaseW, BaseH, EscReal: Double;
  W, H: Integer;
  Bmp: TBitmap;
  IntfImg: TLazIntfImage;
  WriterJPG: TFPWriterJPEG;
begin
  if Caso = nil then
    raise Exception.Create('Nenhum caso ativo para exportar.');

  Esc := EnsureRange(Escala, 1, 4);
  CalcularLimitesGrafo(Caso, MinX, MinY, MaxX, MaxY, ModoSolto);
  Margem := 40.0;
  BaseW := Max(320.0, (MaxX - MinX) + 2 * Margem);
  BaseH := Max(220.0, (MaxY - MinY) + 2 * Margem);
  EscReal := Min(Double(Esc), Min(MAX_DIM_RASTER / BaseW, MAX_DIM_RASTER / BaseH));
  if EscReal < 0.15 then EscReal := 0.15;

  W := Max(320, Round(BaseW * EscReal));
  H := Max(220, Round(BaseH * EscReal));

  Bmp := TBitmap.Create;
  IntfImg := nil;
  WriterJPG := nil;
  try
    Bmp.SetSize(W, H);
    RenderizarGrafoEmCanvas(
      Bmp.Canvas, Caso,
      (-MinX + Margem) * EscReal,
      (-MinY + Margem) * EscReal,
      EscReal,
      TemaEscuro,
      True,
      W, H,
      '', '', '', '', '', '', '',
      ModoSolto, False, 10
    );

    IntfImg := Bmp.CreateIntfImage;
    WriterJPG := TFPWriterJPEG.Create;
    WriterJPG.CompressionQuality := 92;
    IntfImg.SaveToFile(Caminho, WriterJPG);
  finally
    WriterJPG.Free;
    IntfImg.Free;
    Bmp.Free;
  end;
end;

function EncontrarFonteTTFSistema(out DirFonte, ArqFonte: string): Boolean;
const
  CAMINHOS: array[0..6] of string = (
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf',
    '/usr/share/fonts/truetype/freefont/FreeSans.ttf',
    '/usr/share/fonts/TTF/DejaVuSans.ttf',
    'C:\Windows\Fonts\segoeui.ttf',
    'C:\Windows\Fonts\arial.ttf',
    '/System/Library/Fonts/Supplemental/Arial.ttf'
  );
var
  I: Integer;
begin
  Result := False;
  DirFonte := '';
  ArqFonte := '';
  for I := Low(CAMINHOS) to High(CAMINHOS) do
  begin
    if FileExists(CAMINHOS[I]) then
    begin
      DirFonte := ExtractFilePath(CAMINHOS[I]);
      ArqFonte := ExtractFileName(CAMINHOS[I]);
      Exit(True);
    end;
  end;
end;

function SanitizarTextoPDFStd(const S: string): string;
begin
  Result := S;
  Result := StringReplace(Result, '→', '->', [rfReplaceAll]);
  Result := StringReplace(Result, '←', '<-', [rfReplaceAll]);
  Result := StringReplace(Result, '↔', '<->', [rfReplaceAll]);
  Result := StringReplace(Result, '⇒', '=>', [rfReplaceAll]);
  Result := StringReplace(Result, '↑', '^', [rfReplaceAll]);
  Result := StringReplace(Result, '↓', 'v', [rfReplaceAll]);
  Result := StringReplace(Result, 'Sᴰ', 'SD', [rfReplaceAll]);
  Result := StringReplace(Result, 'S^Δ', 'S^Delta', [rfReplaceAll]);
  Result := StringReplace(Result, 'Sᴿ⁺', 'SR+', [rfReplaceAll]);
  Result := StringReplace(Result, 'Sᴿ⁻', 'SR-', [rfReplaceAll]);
  Result := StringReplace(Result, 'Sᴾ⁺', 'SP+', [rfReplaceAll]);
  Result := StringReplace(Result, 'Sᴾ⁻', 'SP-', [rfReplaceAll]);
  Result := StringReplace(Result, '∅', 'Extincao', [rfReplaceAll]);
  Result := StringReplace(Result, 'Δ', 'Delta', [rfReplaceAll]);
  Result := StringReplace(Result, '≥', '>=', [rfReplaceAll]);
  Result := StringReplace(Result, '•', '-', [rfReplaceAll]);
  Result := StringReplace(Result, '▸', '>', [rfReplaceAll]);
  Result := StringReplace(Result, '—', '-', [rfReplaceAll]);
  Result := StringReplace(Result, '…', '...', [rfReplaceAll]);
end;

procedure ExportarPDF(Caso: TCaso; const Caminho: string);
var
  Doc: TPDFDocument;
  Sec: TPDFSection;
  Page: TPDFPage;
  FontReg, FontBold: Integer;
  UsarTTF: Boolean;
  DirFonte, ArqFonte: string;
  Y: TPDFFloat;
  Analises: TStringList;
  I, J: Integer;
  Comp: TComportamento;
  L: TLinha;
  Nota: TNotaCaderno;
  Q: TQueixaOBM;
  Pin: TPinpoint;
  Et: TEtapaTimelineOBM;
  Interv: TIntervencaoOBM;
  NumSecao: Integer;

  procedure NovaPagina;
  begin
    Page := Doc.Pages.AddPage;
    Page.PaperType := ptA4;
    Page.UnitOfMeasure := uomMillimeters;
    Sec.AddPage(Page);
    Y := 18.0;
  end;

  procedure EscreverLinha(const Texto: string; TamFonte: Integer; Negrito: Boolean; CorRGB: TARGBColor = $000000);
  var
    Wrap: TStringList;
    K, MaxChars: Integer;
    TxtFinal: string;
  begin
    if UsarTTF then
      TxtFinal := Texto
    else
      TxtFinal := SanitizarTextoPDFStd(Texto);

    MaxChars := Round(170.0 / (TamFonte * 0.21));
    if MaxChars < 40 then MaxChars := 40;

    Wrap := QuebrarLinhasSimples(TxtFinal, MaxChars, 200);
    try
      for K := 0 to Wrap.Count - 1 do
      begin
        if Y > 278.0 then NovaPagina;
        if Negrito then
          Page.SetFont(FontBold, TamFonte)
        else
          Page.SetFont(FontReg, TamFonte);
        Page.SetColor(CorRGB, False);
        Page.WriteText(18.0, Y, Wrap[K]);
        Y := Y + (TamFonte * 0.48 + 1.5);
      end;
    finally
      Wrap.Free;
    end;
  end;

begin
  if Caso = nil then
    raise Exception.Create('Nenhum caso ativo para exportar.');

  Doc := TPDFDocument.Create(nil);
  Analises := TStringList.Create;
  try
    UsarTTF := EncontrarFonteTTFSistema(DirFonte, ArqFonte);
    if UsarTTF then
    begin
      Doc.Options := [poPageOriginAtTop];
      Doc.FontDirectory := DirFonte;
    end
    else
      Doc.Options := [poPageOriginAtTop, poNoEmbeddedFonts];

    Doc.Infos.Title := 'BFA - Análise Funcional: ' + IfThen(Trim(Caso.Codigo) <> '', Caso.Codigo, '(sem nome)');
    Doc.Infos.Author := 'BFA (Análise Funcional do Comportamento)';
    Doc.Infos.CreationDate := Now;
    Doc.StartDocument;

    if UsarTTF then
    begin
      FontReg := Doc.AddFont(ArqFonte, 'Sans');
      FontBold := FontReg;
    end
    else
    begin
      FontReg := Doc.AddFont('Helvetica');
      FontBold := Doc.AddFont('Helvetica-Bold');
    end;

    Sec := Doc.Sections.AddSection;
    NovaPagina;

    EscreverLinha('BFA — Relatório de Análise Funcional do Comportamento', 15, True, $1E3A5F);
    EscreverLinha(Format('Caso: %s   |   Gerado em: %s',
      [IfThen(Trim(Caso.Codigo) <> '', Caso.Codigo, '(sem nome)'), DataHoraISOAtual]), 10, False, $555555);
    if Trim(Caso.Observacoes) <> '' then
      EscreverLinha('Observações do caso: ' + Caso.Observacoes, 9, False, $333333);
    Y := Y + 3.0;

    EscreverLinha(AVISO_CLINICO_DESCRITIVO, 8, True, $8A4B08);
    Y := Y + 4.0;

    EscreverLinha('1. Comportamentos-Alvo', 12, True, $1E3A5F);
    if Caso.Comportamentos.Count = 0 then
      EscreverLinha('(Nenhum comportamento-alvo cadastrado)', 9, False)
    else
      for I := 0 to Caso.Comportamentos.Count - 1 do
      begin
        Comp := Caso.Comportamentos[I];
        EscreverLinha(Format('• %s [%s | %s]: %s',
          [Comp.Nome, Comp.Status, Comp.CorHex, Comp.DefinicaoOperacional]), 9, False);
      end;
    Y := Y + 4.0;

    EscreverLinha('2. Contingências Registradas (A → R → C)', 12, True, $1E3A5F);
    if Caso.Linhas.Count = 0 then
      EscreverLinha('(Nenhuma contingência registrada)', 9, False)
    else
      for I := 0 to Caso.Linhas.Count - 1 do
      begin
        L := Caso.Linhas[I];
        Comp := Caso.BuscarComportamentoPorId(L.ComportamentoId);
        EscreverLinha(Format('#%d | %s | %s | Comportamento: %s | Função: %s | Contagem: %d',
          [L.NumeroCurto, L.Data, L.Fase,
           IfThen(Comp <> nil, Comp.Nome, '(não atribuído)'),
           IfThen(Trim(L.Funcao) <> '', L.Funcao, '—'),
           L.Contagem]), 9, True, $222222);
        EscreverLinha('   A (Antecedente): ' + L.Antecedente, 9, False);
        EscreverLinha('   R (Resposta): ' + L.Resposta, 9, False);
        EscreverLinha('   C (Consequência): ' + L.Consequencia, 9, False);
        if Trim(L.OperacaoMotivadora) <> '' then
          EscreverLinha('   MO: ' + L.OperacaoMotivadora, 8, False, $444444);
        if L.LigaSeA.Count > 0 then
          EscreverLinha('   Liga-se a: ' + FormatarLigacoes(Caso, L), 8, False, $444444);
        if Trim(L.Observacoes) <> '' then
          EscreverLinha('   Obs.: ' + L.Observacoes, 8, False, $444444);
        Y := Y + 2.5;
      end;

    Y := Y + 3.0;
    EscreverLinha('3. Análises Descritivas', 12, True, $1E3A5F);
    PreencherResumoAnalises(Caso, Analises);
    for I := 0 to Analises.Count - 1 do
      if Trim(Analises[I]) <> '' then
        EscreverLinha(Analises[I], 9, Pos('===', Analises[I]) > 0);

    Y := Y + 4.0;
    EscreverLinha('4. Caderno de Hipóteses', 12, True, $1E3A5F);
    if Caso.Notas.Count = 0 then
      EscreverLinha('(Nenhuma nota registrada)', 9, False)
    else
      for I := 0 to Caso.Notas.Count - 1 do
      begin
        Nota := Caso.Notas[I];
        EscreverLinha(Format('• [%s | %s | %s] %s',
          [NomeTipoNotaAmigavel(Nota.Tipo), NomeStatusNotaAmigavel(Nota.Status),
           Nota.DataHora, Nota.Texto]), 9, False);
        if Nota.Referencias.Count > 0 then
          EscreverLinha('   Referências: ' + Nota.Referencias.CommaText, 8, False, $555555);
      end;

    // Seções condicionais de Pinpoints & OBM (omitidas se todas as listas OBM estiverem vazias)
    if CasoTemDadosOBM(Caso) then
    begin
      NumSecao := 5;
      Y := Y + 5.0;
      EscreverLinha(AVISO_OBM_EXPORTACAO, 8, True, $8A4B08);
      Y := Y + 3.0;

      if Caso.QueixasOBM.Count > 0 then
      begin
        EscreverLinha(Format('%d. Queixas → Evidências → Medidas (OBM)', [NumSecao]), 12, True, $1E3A5F);
        Inc(NumSecao);
        for I := 0 to Caso.QueixasOBM.Count - 1 do
        begin
          Q := Caso.QueixasOBM[I];
          EscreverLinha(Format('• Queixa %d: %s', [I + 1, Q.Queixa]), 9, True, $222222);
          if Trim(Q.Evidencia) <> '' then
            EscreverLinha('   Evidência observável: ' + Q.Evidencia, 9, False);
          if Trim(Q.ObservavelMedida) <> '' then
            EscreverLinha('   Observável / medida: ' + Q.ObservavelMedida, 9, False);
          Y := Y + 1.5;
        end;
        Y := Y + 3.0;
      end;

      if Caso.Pinpoints.Count > 0 then
      begin
        EscreverLinha(Format('%d. Pinpoints & Recorte Prioritário (OBM)', [NumSecao]), 12, True, $1E3A5F);
        Inc(NumSecao);
        for I := 0 to Caso.Pinpoints.Count - 1 do
        begin
          Pin := Caso.Pinpoints[I];
          EscreverLinha(Format('• %s%s',
            [IfThen(Pin.Prioritario, '[★ PRIORITÁRIO] ', ''), Pin.Descricao]), 10, True, $1E3A5F);
          if Trim(Pin.PessoaFuncao) <> '' then
            EscreverLinha('   Pessoa / Função: ' + Pin.PessoaFuncao, 9, False);
          if Trim(Pin.MedidaPossivel) <> '' then
            EscreverLinha('   Medida possível: ' + Pin.MedidaPossivel, 9, False);
          if Trim(Pin.ImportanciaSistema) <> '' then
            EscreverLinha('   Importância no sistema: ' + Pin.ImportanciaSistema, 9, False);
          if Trim(Pin.JustificativaPrioridade) <> '' then
            EscreverLinha('   Justificativa da prioridade: ' + Pin.JustificativaPrioridade, 9, False);
          if Trim(Pin.DefinicaoOperacional) <> '' then
            EscreverLinha('   Definição operacional: ' + Pin.DefinicaoOperacional, 9, False);
          if Trim(Pin.UnidadeMedida) <> '' then
            EscreverLinha('   Unidade de medida: ' + Pin.UnidadeMedida, 9, False);
          if Trim(Pin.FonteDados) <> '' then
            EscreverLinha('   Fonte dos dados: ' + Pin.FonteDados, 9, False);
          if Trim(Pin.FrequenciaColeta) <> '' then
            EscreverLinha('   Frequência de coleta: ' + Pin.FrequenciaColeta, 9, False);
          if Trim(Pin.LinhaBase) <> '' then
            EscreverLinha('   Linha de base: ' + Pin.LinhaBase, 9, False);
          if Trim(Pin.IndicadoresContexto) <> '' then
            EscreverLinha('   Indicadores de contexto: ' + Pin.IndicadoresContexto, 9, False);
          if Trim(Pin.CriterioMelhora) <> '' then
            EscreverLinha('   Critério de melhora: ' + Pin.CriterioMelhora, 9, False);
          if Trim(Pin.ManutencaoMelhora) <> '' then
            EscreverLinha('   Manutenção da melhora: ' + Pin.ManutencaoMelhora, 9, False);
          if Trim(Pin.IndicadorEfeitoColateral) <> '' then
            EscreverLinha('   Indicador de efeito colateral: ' + Pin.IndicadorEfeitoColateral, 9, False);
          if Trim(Pin.ResultadosEsperados) <> '' then
            EscreverLinha('   Resultados esperados: ' + Pin.ResultadosEsperados, 9, False);

          if Pin.Timeline.Count > 0 then
          begin
            EscreverLinha('   Timeline A → B → A'':', 9, True, $2E5B88);
            for J := 0 to Pin.Timeline.Count - 1 do
            begin
              Et := Pin.Timeline[J];
              EscreverLinha(Format('     - [%s | %s] %s', [Et.Fase, Et.Periodo, Et.OQueAcontece]), 8, False);
              if Trim(Et.DadosColetados) <> '' then
                EscreverLinha('       Dados coletados: ' + Et.DadosColetados, 8, False, $444444);
              if Trim(Et.Responsavel) <> '' then
                EscreverLinha('       Responsável: ' + Et.Responsavel, 8, False, $444444);
            end;
          end;
          Y := Y + 2.5;
        end;
        Y := Y + 2.0;
      end;

      if Caso.IntervencoesOBM.Count > 0 then
      begin
        EscreverLinha(Format('%d. Plano de Intervenção OBM', [NumSecao]), 12, True, $1E3A5F);
        for I := 0 to Caso.IntervencoesOBM.Count - 1 do
        begin
          Interv := Caso.IntervencoesOBM[I];
          EscreverLinha(Format('• %s (Responsável: %s)',
            [Interv.Componente, IfThen(Trim(Interv.Responsavel) <> '', Interv.Responsavel, '—')]), 9, True, $222222);
          if Trim(Interv.PinpointId) <> '' then
            EscreverLinha('   Pinpoint vinculado: ' + NomePinpointPorId(Caso, Interv.PinpointId), 8, False, $444444);
          if Trim(Interv.MudancaContingencia) <> '' then
            EscreverLinha('   Mudança de contingência: ' + Interv.MudancaContingencia, 9, False);
          if Trim(Interv.VerificacaoIntegridade) <> '' then
            EscreverLinha('   Verificação de integridade: ' + Interv.VerificacaoIntegridade, 9, False);
          Y := Y + 1.5;
        end;
      end;
    end;

    Doc.SaveToFile(Caminho);
  finally
    Analises.Free;
    Doc.Free;
  end;
end;

procedure ExportarMarkdown(Caso: TCaso; const Caminho: string);
var
  SL, Analises: TStringList;
  I, J, NumSecao: Integer;
  Comp: TComportamento;
  L: TLinha;
  Nota: TNotaCaderno;
  Q: TQueixaOBM;
  Pin: TPinpoint;
  Et: TEtapaTimelineOBM;
  Interv: TIntervencaoOBM;

  function EscMD(const S: string): string;
  begin
    Result := StringReplace(StringReplace(S, '|', '/', [rfReplaceAll]), LineEnding, ' ', [rfReplaceAll]);
  end;
begin
  if Caso = nil then
    raise Exception.Create('Nenhum caso ativo para exportar.');

  SL := TStringList.Create;
  Analises := TStringList.Create;
  try
    SL.Add('# BFA — Análise Funcional do Comportamento');
    SL.Add('');
    SL.Add('- **Caso:** ' + IfThen(Trim(Caso.Codigo) <> '', Caso.Codigo, '(sem nome)'));
    SL.Add('- **Criado em:** ' + Caso.CriadoEm);
    SL.Add('- **Exportado em:** ' + DataHoraISOAtual);
    if Trim(Caso.Observacoes) <> '' then
      SL.Add('- **Observações:** ' + Caso.Observacoes);
    SL.Add('');
    SL.Add('> **' + AVISO_CLINICO_DESCRITIVO + '**');
    SL.Add('');

    SL.Add('## 1. Comportamentos-Alvo');
    SL.Add('');
    if Caso.Comportamentos.Count = 0 then
      SL.Add('_Nenhum comportamento-alvo cadastrado._')
    else
      for I := 0 to Caso.Comportamentos.Count - 1 do
      begin
        Comp := Caso.Comportamentos[I];
        SL.Add(Format('- **%s** (`%s`, cor `%s`): %s',
          [Comp.Nome, Comp.Status, Comp.CorHex, Comp.DefinicaoOperacional]));
      end;
    SL.Add('');

    SL.Add('## 2. Tabela de Contingências (A → R → C)');
    SL.Add('');
    SL.Add('| # | Data | Fase | Comportamento | Antecedente | Resposta | Consequência | Função | MO / Obs | Liga-se a |');
    SL.Add('|---|---|---|---|---|---|---|---|---|---|');
    for I := 0 to Caso.Linhas.Count - 1 do
    begin
      L := Caso.Linhas[I];
      Comp := Caso.BuscarComportamentoPorId(L.ComportamentoId);
      SL.Add(Format('| #%d | %s | %s | %s | %s | %s | %s | %s | %s | %s |', [
        L.NumeroCurto,
        StringReplace(L.Data, '|', '/', [rfReplaceAll]),
        StringReplace(L.Fase, '|', '/', [rfReplaceAll]),
        StringReplace(IfThen(Comp <> nil, Comp.Nome, ''), '|', '/', [rfReplaceAll]),
        StringReplace(L.Antecedente, '|', '/', [rfReplaceAll]),
        StringReplace(L.Resposta, '|', '/', [rfReplaceAll]),
        StringReplace(L.Consequencia, '|', '/', [rfReplaceAll]),
        StringReplace(L.Funcao, '|', '/', [rfReplaceAll]),
        StringReplace(Trim(L.OperacaoMotivadora + ' ' + L.Observacoes), '|', '/', [rfReplaceAll]),
        FormatarLigacoes(Caso, L)
      ]));
    end;
    SL.Add('');

    SL.Add('## 3. Análises Descritivas');
    SL.Add('');
    PreencherResumoAnalises(Caso, Analises);
    SL.Add('```text');
    SL.AddStrings(Analises);
    SL.Add('```');
    SL.Add('');

    SL.Add('## 4. Caderno de Hipóteses');
    SL.Add('');
    if Caso.Notas.Count = 0 then
      SL.Add('_Nenhuma nota registrada._')
    else
      for I := 0 to Caso.Notas.Count - 1 do
      begin
        Nota := Caso.Notas[I];
        SL.Add(Format('### %s — %s (%s)', [
          NomeTipoNotaAmigavel(Nota.Tipo),
          NomeStatusNotaAmigavel(Nota.Status),
          Nota.DataHora
        ]));
        SL.Add('');
        SL.Add(Nota.Texto);
        if Nota.Referencias.Count > 0 then
        begin
          SL.Add('');
          SL.Add('**Referências:** ' + Nota.Referencias.CommaText);
        end;
        SL.Add('');
      end;

    if CasoTemDadosOBM(Caso) then
    begin
      NumSecao := 5;
      SL.Add('> **' + AVISO_OBM_EXPORTACAO + '**');
      SL.Add('');

      if Caso.QueixasOBM.Count > 0 then
      begin
        SL.Add(Format('## %d. Queixas → Evidências → Medidas (OBM)', [NumSecao]));
        Inc(NumSecao);
        SL.Add('');
        SL.Add('| # | Queixa | Evidência observável | Observável / Medida |');
        SL.Add('|---|---|---|---|');
        for I := 0 to Caso.QueixasOBM.Count - 1 do
        begin
          Q := Caso.QueixasOBM[I];
          SL.Add(Format('| %d | %s | %s | %s |',
            [I + 1, EscMD(Q.Queixa), EscMD(Q.Evidencia), EscMD(Q.ObservavelMedida)]));
        end;
        SL.Add('');
      end;

      if Caso.Pinpoints.Count > 0 then
      begin
        SL.Add(Format('## %d. Pinpoints & Recorte Prioritário (OBM)', [NumSecao]));
        Inc(NumSecao);
        SL.Add('');
        for I := 0 to Caso.Pinpoints.Count - 1 do
        begin
          Pin := Caso.Pinpoints[I];
          SL.Add(Format('### %s%s',
            [IfThen(Pin.Prioritario, '★ PRIORITÁRIO — ', ''), Pin.Descricao]));
          SL.Add('');
          if Trim(Pin.PessoaFuncao) <> '' then SL.Add('- **Pessoa / Função:** ' + Pin.PessoaFuncao);
          if Trim(Pin.MedidaPossivel) <> '' then SL.Add('- **Medida possível:** ' + Pin.MedidaPossivel);
          if Trim(Pin.ImportanciaSistema) <> '' then SL.Add('- **Importância no sistema:** ' + Pin.ImportanciaSistema);
          if Trim(Pin.JustificativaPrioridade) <> '' then SL.Add('- **Justificativa da prioridade:** ' + Pin.JustificativaPrioridade);
          if Trim(Pin.DefinicaoOperacional) <> '' then SL.Add('- **Definição operacional:** ' + Pin.DefinicaoOperacional);
          if Trim(Pin.UnidadeMedida) <> '' then SL.Add('- **Unidade de medida:** ' + Pin.UnidadeMedida);
          if Trim(Pin.FonteDados) <> '' then SL.Add('- **Fonte dos dados:** ' + Pin.FonteDados);
          if Trim(Pin.FrequenciaColeta) <> '' then SL.Add('- **Frequência de coleta:** ' + Pin.FrequenciaColeta);
          if Trim(Pin.LinhaBase) <> '' then SL.Add('- **Linha de base:** ' + Pin.LinhaBase);
          if Trim(Pin.IndicadoresContexto) <> '' then SL.Add('- **Indicadores de contexto:** ' + Pin.IndicadoresContexto);
          if Trim(Pin.CriterioMelhora) <> '' then SL.Add('- **Critério de melhora:** ' + Pin.CriterioMelhora);
          if Trim(Pin.ManutencaoMelhora) <> '' then SL.Add('- **Manutenção da melhora:** ' + Pin.ManutencaoMelhora);
          if Trim(Pin.IndicadorEfeitoColateral) <> '' then SL.Add('- **Indicador de efeito colateral:** ' + Pin.IndicadorEfeitoColateral);
          if Trim(Pin.ResultadosEsperados) <> '' then SL.Add('- **Resultados esperados:** ' + Pin.ResultadosEsperados);

          if Pin.Timeline.Count > 0 then
          begin
            SL.Add('');
            SL.Add('#### Timeline A → B → A''');
            SL.Add('');
            SL.Add('| Fase | Período | O que acontece | Dados coletados | Responsável |');
            SL.Add('|---|---|---|---|---|');
            for J := 0 to Pin.Timeline.Count - 1 do
            begin
              Et := Pin.Timeline[J];
              SL.Add(Format('| %s | %s | %s | %s | %s |',
                [EscMD(Et.Fase), EscMD(Et.Periodo), EscMD(Et.OQueAcontece),
                 EscMD(Et.DadosColetados), EscMD(Et.Responsavel)]));
            end;
          end;
          SL.Add('');
        end;
      end;

      if Caso.IntervencoesOBM.Count > 0 then
      begin
        SL.Add(Format('## %d. Plano de Intervenção OBM', [NumSecao]));
        SL.Add('');
        SL.Add('| Componente | Pinpoint | Responsável | Mudança de contingência | Verificação de integridade |');
        SL.Add('|---|---|---|---|---|');
        for I := 0 to Caso.IntervencoesOBM.Count - 1 do
        begin
          Interv := Caso.IntervencoesOBM[I];
          SL.Add(Format('| %s | %s | %s | %s | %s |', [
            EscMD(Interv.Componente),
            EscMD(NomePinpointPorId(Caso, Interv.PinpointId)),
            EscMD(Interv.Responsavel),
            EscMD(Interv.MudancaContingencia),
            EscMD(Interv.VerificacaoIntegridade)
          ]));
        end;
        SL.Add('');
      end;
    end;

    SalvarTextoUTF8(Caminho, UTF8String(SL.Text), False);
  finally
    Analises.Free;
    SL.Free;
  end;
end;

function ParagrafoDocx(const Texto: string; const Estilo: string = ''; Negrito: Boolean = False): string;
var
  PPr, RPr: string;
begin
  if Estilo <> '' then
    PPr := '<w:pPr><w:pStyle w:val="' + Estilo + '"/></w:pPr>'
  else
    PPr := '';
  if Negrito then
    RPr := '<w:rPr><w:b/></w:rPr>'
  else
    RPr := '';
  Result := '<w:p>' + PPr + '<w:r>' + RPr + '<w:t xml:space="preserve">' +
    EscaparXML(Texto) + '</w:t></w:r></w:p>';
end;

function CelulaDocx(const Texto: string; Cabecalho: Boolean = False): string;
var
  Shd: string;
begin
  if Cabecalho then
    Shd := '<w:tcPr><w:shd w:val="clear" w:color="auto" w:fill="E8EEF5"/></w:tcPr>'
  else
    Shd := '';
  Result := '<w:tc>' + Shd + ParagrafoDocx(Texto, '', Cabecalho) + '</w:tc>';
end;

procedure AdicionarStringNoZip(Zip: TZipper; const NomeInterno: string; const Conteudo: UTF8String; Streams: TFPList);
var
  MS: TMemoryStream;
begin
  MS := TMemoryStream.Create;
  if Length(Conteudo) > 0 then
  begin
    MS.WriteBuffer(Conteudo[1], Length(Conteudo));
    MS.Position := 0;
  end;
  Streams.Add(MS);
  Zip.Entries.AddFileEntry(MS, NomeInterno);
end;

procedure ExportarDOCX(Caso: TCaso; const Caminho: string);
const
  CONTENT_TYPES =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">' +
    '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>' +
    '<Default Extension="xml" ContentType="application/xml"/>' +
    '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>' +
    '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>' +
    '</Types>';

  ROOT_RELS =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">' +
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>' +
    '</Relationships>';

  DOC_RELS =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">' +
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>' +
    '</Relationships>';

  STYLES_XML =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
    '<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">' +
    '<w:style w:type="paragraph" w:default="1" w:styleId="Normal">' +
    '<w:name w:val="Normal"/><w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri"/><w:sz w:val="21"/></w:rPr></w:style>' +
    '<w:style w:type="paragraph" w:styleId="Heading1">' +
    '<w:name w:val="heading 1"/><w:pPr><w:spacing w:before="240" w:after="120"/></w:pPr>' +
    '<w:rPr><w:b/><w:color w:val="1E3A5F"/><w:sz w:val="32"/></w:rPr></w:style>' +
    '<w:style w:type="paragraph" w:styleId="Heading2">' +
    '<w:name w:val="heading 2"/><w:pPr><w:spacing w:before="200" w:after="80"/></w:pPr>' +
    '<w:rPr><w:b/><w:color w:val="2E5B88"/><w:sz w:val="26"/></w:rPr></w:style>' +
    '</w:styles>';
  TBL_BORDERS =
    '<w:tbl><w:tblPr><w:tblBorders>' +
    '<w:top w:val="single" w:sz="4" w:color="CCCCCC"/>' +
    '<w:left w:val="single" w:sz="4" w:color="CCCCCC"/>' +
    '<w:bottom w:val="single" w:sz="4" w:color="CCCCCC"/>' +
    '<w:right w:val="single" w:sz="4" w:color="CCCCCC"/>' +
    '<w:insideH w:val="single" w:sz="4" w:color="DDDDDD"/>' +
    '<w:insideV w:val="single" w:sz="4" w:color="DDDDDD"/>' +
    '</w:tblBorders></w:tblPr>';
var
  Body, Analises: TStringList;
  I, J, NumSecao: Integer;
  Comp: TComportamento;
  L: TLinha;
  Nota: TNotaCaderno;
  Q: TQueixaOBM;
  Pin: TPinpoint;
  Et: TEtapaTimelineOBM;
  Interv: TIntervencaoOBM;
  DocXML: UTF8String;
  Zip: TZipper;
  Streams: TFPList;
begin
  if Caso = nil then
    raise Exception.Create('Nenhum caso ativo para exportar.');

  Body := TStringList.Create;
  Analises := TStringList.Create;
  Zip := TZipper.Create;
  Streams := TFPList.Create;
  try
    Body.Add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    Body.Add('<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>');

    Body.Add(ParagrafoDocx('BFA — Análise Funcional do Comportamento', 'Heading1'));
    Body.Add(ParagrafoDocx('Caso: ' + IfThen(Trim(Caso.Codigo) <> '', Caso.Codigo, '(sem nome)') +
      '   |   Exportado em: ' + DataHoraISOAtual, '', True));
    if Trim(Caso.Observacoes) <> '' then
      Body.Add(ParagrafoDocx('Observações: ' + Caso.Observacoes));
    Body.Add(ParagrafoDocx(AVISO_CLINICO_DESCRITIVO, '', True));

    Body.Add(ParagrafoDocx('1. Comportamentos-Alvo', 'Heading2'));
    if Caso.Comportamentos.Count = 0 then
      Body.Add(ParagrafoDocx('(Nenhum comportamento-alvo cadastrado)'))
    else
      for I := 0 to Caso.Comportamentos.Count - 1 do
      begin
        Comp := Caso.Comportamentos[I];
        Body.Add(ParagrafoDocx(Format('• %s [%s | %s]: %s',
          [Comp.Nome, Comp.Status, Comp.CorHex, Comp.DefinicaoOperacional])));
      end;

    Body.Add(ParagrafoDocx('2. Contingências (A → R → C)', 'Heading2'));
    Body.Add('<w:tbl><w:tblPr><w:tblBorders>' +
      '<w:top w:val="single" w:sz="4" w:color="CCCCCC"/>' +
      '<w:left w:val="single" w:sz="4" w:color="CCCCCC"/>' +
      '<w:bottom w:val="single" w:sz="4" w:color="CCCCCC"/>' +
      '<w:right w:val="single" w:sz="4" w:color="CCCCCC"/>' +
      '<w:insideH w:val="single" w:sz="4" w:color="DDDDDD"/>' +
      '<w:insideV w:val="single" w:sz="4" w:color="DDDDDD"/>' +
      '</w:tblBorders></w:tblPr>');

    Body.Add('<w:tr>' +
      CelulaDocx('#', True) +
      CelulaDocx('Data / Fase', True) +
      CelulaDocx('Comportamento', True) +
      CelulaDocx('Antecedente', True) +
      CelulaDocx('Resposta', True) +
      CelulaDocx('Consequência', True) +
      CelulaDocx('Função', True) +
      '</w:tr>');

    for I := 0 to Caso.Linhas.Count - 1 do
    begin
      L := Caso.Linhas[I];
      Comp := Caso.BuscarComportamentoPorId(L.ComportamentoId);
      Body.Add('<w:tr>' +
        CelulaDocx('#' + IntToStr(L.NumeroCurto)) +
        CelulaDocx(Trim(L.Data + ' ' + L.Fase)) +
        CelulaDocx(IfThen(Comp <> nil, Comp.Nome, '')) +
        CelulaDocx(L.Antecedente) +
        CelulaDocx(L.Resposta) +
        CelulaDocx(L.Consequencia) +
        CelulaDocx(L.Funcao) +
        '</w:tr>');
    end;
    Body.Add('</w:tbl>');

    Body.Add(ParagrafoDocx('3. Análises Descritivas', 'Heading2'));
    PreencherResumoAnalises(Caso, Analises);
    for I := 0 to Analises.Count - 1 do
      if Trim(Analises[I]) <> '' then
        Body.Add(ParagrafoDocx(Analises[I], '', Pos('===', Analises[I]) > 0));

    Body.Add(ParagrafoDocx('4. Caderno de Hipóteses', 'Heading2'));
    if Caso.Notas.Count = 0 then
      Body.Add(ParagrafoDocx('(Nenhuma nota registrada no caderno)'))
    else
      for I := 0 to Caso.Notas.Count - 1 do
      begin
        Nota := Caso.Notas[I];
        Body.Add(ParagrafoDocx(Format('[%s | %s | %s]',
          [NomeTipoNotaAmigavel(Nota.Tipo), NomeStatusNotaAmigavel(Nota.Status), Nota.DataHora]), '', True));
        Body.Add(ParagrafoDocx(Nota.Texto));
        if Nota.Referencias.Count > 0 then
          Body.Add(ParagrafoDocx('Referências: ' + Nota.Referencias.CommaText));
      end;

    if CasoTemDadosOBM(Caso) then
    begin
      NumSecao := 5;
      Body.Add(ParagrafoDocx(AVISO_OBM_EXPORTACAO, '', True));

      if Caso.QueixasOBM.Count > 0 then
      begin
        Body.Add(ParagrafoDocx(Format('%d. Queixas → Evidências → Medidas (OBM)', [NumSecao]), 'Heading2'));
        Inc(NumSecao);
        Body.Add(TBL_BORDERS);
        Body.Add('<w:tr>' +
          CelulaDocx('#', True) +
          CelulaDocx('Queixa', True) +
          CelulaDocx('Evidência observável', True) +
          CelulaDocx('Observável / Medida', True) +
          '</w:tr>');
        for I := 0 to Caso.QueixasOBM.Count - 1 do
        begin
          Q := Caso.QueixasOBM[I];
          Body.Add('<w:tr>' +
            CelulaDocx(IntToStr(I + 1)) +
            CelulaDocx(Q.Queixa) +
            CelulaDocx(Q.Evidencia) +
            CelulaDocx(Q.ObservavelMedida) +
            '</w:tr>');
        end;
        Body.Add('</w:tbl>');
      end;

      if Caso.Pinpoints.Count > 0 then
      begin
        Body.Add(ParagrafoDocx(Format('%d. Pinpoints & Recorte Prioritário (OBM)', [NumSecao]), 'Heading2'));
        Inc(NumSecao);
        for I := 0 to Caso.Pinpoints.Count - 1 do
        begin
          Pin := Caso.Pinpoints[I];
          Body.Add(ParagrafoDocx(
            IfThen(Pin.Prioritario, '[★ PRIORITÁRIO] ', '') + Pin.Descricao, '', True));
          if Trim(Pin.PessoaFuncao) <> '' then Body.Add(ParagrafoDocx('Pessoa / Função: ' + Pin.PessoaFuncao));
          if Trim(Pin.MedidaPossivel) <> '' then Body.Add(ParagrafoDocx('Medida possível: ' + Pin.MedidaPossivel));
          if Trim(Pin.ImportanciaSistema) <> '' then Body.Add(ParagrafoDocx('Importância no sistema: ' + Pin.ImportanciaSistema));
          if Trim(Pin.JustificativaPrioridade) <> '' then Body.Add(ParagrafoDocx('Justificativa da prioridade: ' + Pin.JustificativaPrioridade));
          if Trim(Pin.DefinicaoOperacional) <> '' then Body.Add(ParagrafoDocx('Definição operacional: ' + Pin.DefinicaoOperacional));
          if Trim(Pin.UnidadeMedida) <> '' then Body.Add(ParagrafoDocx('Unidade de medida: ' + Pin.UnidadeMedida));
          if Trim(Pin.FonteDados) <> '' then Body.Add(ParagrafoDocx('Fonte dos dados: ' + Pin.FonteDados));
          if Trim(Pin.FrequenciaColeta) <> '' then Body.Add(ParagrafoDocx('Frequência de coleta: ' + Pin.FrequenciaColeta));
          if Trim(Pin.LinhaBase) <> '' then Body.Add(ParagrafoDocx('Linha de base: ' + Pin.LinhaBase));
          if Trim(Pin.IndicadoresContexto) <> '' then Body.Add(ParagrafoDocx('Indicadores de contexto: ' + Pin.IndicadoresContexto));
          if Trim(Pin.CriterioMelhora) <> '' then Body.Add(ParagrafoDocx('Critério de melhora: ' + Pin.CriterioMelhora));
          if Trim(Pin.ManutencaoMelhora) <> '' then Body.Add(ParagrafoDocx('Manutenção da melhora: ' + Pin.ManutencaoMelhora));
          if Trim(Pin.IndicadorEfeitoColateral) <> '' then Body.Add(ParagrafoDocx('Indicador de efeito colateral: ' + Pin.IndicadorEfeitoColateral));
          if Trim(Pin.ResultadosEsperados) <> '' then Body.Add(ParagrafoDocx('Resultados esperados: ' + Pin.ResultadosEsperados));

          if Pin.Timeline.Count > 0 then
          begin
            Body.Add(ParagrafoDocx('Timeline A → B → A'':', '', True));
            Body.Add(TBL_BORDERS);
            Body.Add('<w:tr>' +
              CelulaDocx('Fase', True) +
              CelulaDocx('Período', True) +
              CelulaDocx('O que acontece', True) +
              CelulaDocx('Dados coletados', True) +
              CelulaDocx('Responsável', True) +
              '</w:tr>');
            for J := 0 to Pin.Timeline.Count - 1 do
            begin
              Et := Pin.Timeline[J];
              Body.Add('<w:tr>' +
                CelulaDocx(Et.Fase) +
                CelulaDocx(Et.Periodo) +
                CelulaDocx(Et.OQueAcontece) +
                CelulaDocx(Et.DadosColetados) +
                CelulaDocx(Et.Responsavel) +
                '</w:tr>');
            end;
            Body.Add('</w:tbl>');
          end;
        end;
      end;

      if Caso.IntervencoesOBM.Count > 0 then
      begin
        Body.Add(ParagrafoDocx(Format('%d. Plano de Intervenção OBM', [NumSecao]), 'Heading2'));
        Body.Add(TBL_BORDERS);
        Body.Add('<w:tr>' +
          CelulaDocx('Componente', True) +
          CelulaDocx('Pinpoint', True) +
          CelulaDocx('Responsável', True) +
          CelulaDocx('Mudança de contingência', True) +
          CelulaDocx('Verificação de integridade', True) +
          '</w:tr>');
        for I := 0 to Caso.IntervencoesOBM.Count - 1 do
        begin
          Interv := Caso.IntervencoesOBM[I];
          Body.Add('<w:tr>' +
            CelulaDocx(Interv.Componente) +
            CelulaDocx(NomePinpointPorId(Caso, Interv.PinpointId)) +
            CelulaDocx(Interv.Responsavel) +
            CelulaDocx(Interv.MudancaContingencia) +
            CelulaDocx(Interv.VerificacaoIntegridade) +
            '</w:tr>');
        end;
        Body.Add('</w:tbl>');
      end;
    end;

    Body.Add('</w:body></w:document>');
    DocXML := UTF8String(Body.Text);

    Zip.FileName := Caminho;
    AdicionarStringNoZip(Zip, '[Content_Types].xml', CONTENT_TYPES, Streams);
    AdicionarStringNoZip(Zip, '_rels/.rels', ROOT_RELS, Streams);
    AdicionarStringNoZip(Zip, 'word/_rels/document.xml.rels', DOC_RELS, Streams);
    AdicionarStringNoZip(Zip, 'word/styles.xml', STYLES_XML, Streams);
    AdicionarStringNoZip(Zip, 'word/document.xml', DocXML, Streams);
    Zip.ZipAllFiles;
  finally
    for I := 0 to Streams.Count - 1 do
      TObject(Streams[I]).Free;
    Streams.Free;
    Zip.Free;
    Analises.Free;
    Body.Free;
  end;
end;

{ --- Exportação gráfica do Organograma Funcional (SVG / PNG / JPG) --- }

procedure CalcularLimitesOrganograma(Caso: TCaso; out MinX, MinY, MaxX, MaxY: Double);
var
  I, K: Integer;
  No: TNoOrganograma;
  Pts: TPontosWorld;
begin
  if (Caso = nil) or (Caso.Organograma.Nos.Count = 0) then
  begin
    MinX := 0; MinY := 0; MaxX := 480; MaxY := 280;
    Exit;
  end;

  No := Caso.Organograma.Nos[0];
  MinX := No.X;
  MinY := No.Y;
  MaxX := No.X + No.Largura;
  MaxY := No.Y + No.Altura;

  for I := 1 to Caso.Organograma.Nos.Count - 1 do
  begin
    No := Caso.Organograma.Nos[I];
    if No.X < MinX then MinX := No.X;
    if No.Y < MinY then MinY := No.Y;
    if No.X + No.Largura > MaxX then MaxX := No.X + No.Largura;
    if No.Y + No.Altura > MaxY then MaxY := No.Y + No.Altura;
  end;

  for I := 0 to Caso.Organograma.Arestas.Count - 1 do
  begin
    CalcularPontosRotaOrganograma(Caso, Caso.Organograma.Arestas[I], Pts);
    for K := 0 to High(Pts) do
    begin
      if Pts[K].X < MinX then MinX := Pts[K].X;
      if Pts[K].Y < MinY then MinY := Pts[K].Y;
      if Pts[K].X > MaxX then MaxX := Pts[K].X;
      if Pts[K].Y > MaxY then MaxY := Pts[K].Y;
    end;
  end;
end;

procedure ExportarOrganogramaSVG(Caso: TCaso; const Caminho: string; TemaEscuro: Boolean);
var
  SL, WrapTxt: TStringList;
  MinX, MinY, MaxX, MaxY, W, H, Margem: Double;
  FS: TFormatSettings;
  I, K, IdxP, PrevIdx: Integer;
  No: TNoOrganograma;
  Ar: TArestaOrganograma;
  Pts: TPontosWorld;
  CorFundo, CorCard, CorTexto, CorTextoSec, CorNoHex, CorSetaHex, CorSeloHex: string;
  DashAttr, PtsStr, SeloTxt, Etiqueta: string;
  PX, PY, EndX, EndY, PrevX, PrevY, Ang, TamSeta, Ax1, Ay1, Ax2, Ay2: Double;
  TotalLen, AcumLen, SegLen, F, MidX, MidY, LW, X1, Y1, YCur, SeloW: Double;
begin
  if Caso = nil then
    raise Exception.Create('Nenhum caso ativo para exportar.');

  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';

  CalcularLimitesOrganograma(Caso, MinX, MinY, MaxX, MaxY);
  Margem := 45.0;
  W := Max(420.0, (MaxX - MinX) + 2 * Margem);
  H := Max(260.0, (MaxY - MinY) + 2 * Margem);

  if TemaEscuro then
  begin
    CorFundo := '#1B1815';
    CorCard := '#28231E';
    CorTexto := '#EFE8E1';
    CorTextoSec := '#B5A99D';
  end
  else
  begin
    CorFundo := '#FAF8F5';
    CorCard := '#FFFFFF';
    CorTexto := '#2C221A';
    CorTextoSec := '#6E6258';
  end;

  SL := TStringList.Create;
  try
    SL.Add('<?xml version="1.0" encoding="UTF-8"?>');
    SL.Add(Format('<svg xmlns="http://www.w3.org/2000/svg" width="%.0f" height="%.0f" viewBox="0 0 %.1f %.1f">',
      [W, H, W, H], FS));
    SL.Add(Format('  <rect width="100%%" height="100%%" fill="%s"/>', [CorFundo]));

    // Arestas (Trabalho = sólida, Informação = tracejada, Supervisão = pontilhada)
    for I := 0 to Caso.Organograma.Arestas.Count - 1 do
    begin
      Ar := Caso.Organograma.Arestas[I];
      CalcularPontosRotaOrganograma(Caso, Ar, Pts);
      if Length(Pts) < 2 then Continue;

      CorSetaHex := CorParaHex(CorTipoSetaOrganograma(Ar.TipoSeta, TemaEscuro));
      case Ar.TipoSeta of
        tsoInformacao: DashAttr := ' stroke-dasharray="8,5"';
        tsoSupervisao: DashAttr := ' stroke-dasharray="2.5,4.5"';
      else
        DashAttr := '';
      end;

      PtsStr := '';
      TotalLen := 0.0;
      for IdxP := 0 to High(Pts) do
      begin
        PX := Pts[IdxP].X - MinX + Margem;
        PY := Pts[IdxP].Y - MinY + Margem;
        if PtsStr <> '' then PtsStr := PtsStr + ' ';
        PtsStr := PtsStr + Format('%.1f,%.1f', [PX, PY], FS);
        if IdxP > 0 then
          TotalLen := TotalLen + Hypot(Pts[IdxP].X - Pts[IdxP - 1].X, Pts[IdxP].Y - Pts[IdxP - 1].Y);
      end;

      SL.Add(Format('  <polyline points="%s" fill="none" stroke="%s" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"%s/>',
        [PtsStr, CorSetaHex, DashAttr], FS));

      PrevIdx := Length(Pts) - 2;
      while (PrevIdx > 0) and
            (Abs(Pts[High(Pts)].X - Pts[PrevIdx].X) + Abs(Pts[High(Pts)].Y - Pts[PrevIdx].Y) < 2.0) do
        Dec(PrevIdx);
      EndX := Pts[High(Pts)].X - MinX + Margem;
      EndY := Pts[High(Pts)].Y - MinY + Margem;
      PrevX := Pts[PrevIdx].X - MinX + Margem;
      PrevY := Pts[PrevIdx].Y - MinY + Margem;
      Ang := ArcTan2(EndY - PrevY, EndX - PrevX);
      TamSeta := 10.0;
      Ax1 := EndX - TamSeta * Cos(Ang - 0.42);
      Ay1 := EndY - TamSeta * Sin(Ang - 0.42);
      Ax2 := EndX - TamSeta * Cos(Ang + 0.42);
      Ay2 := EndY - TamSeta * Sin(Ang + 0.42);
      SL.Add(Format('  <polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="%s"/>',
        [EndX, EndY, Ax1, Ay1, Ax2, Ay2, CorSetaHex], FS));

      if (Trim(Ar.Rotulo) <> '') and (TotalLen > 1.0) then
      begin
        AcumLen := 0.0;
        MidX := EndX;
        MidY := EndY;
        for IdxP := 0 to Length(Pts) - 2 do
        begin
          SegLen := Hypot(Pts[IdxP + 1].X - Pts[IdxP].X, Pts[IdxP + 1].Y - Pts[IdxP].Y);
          if AcumLen + SegLen >= TotalLen * 0.5 then
          begin
            if SegLen > 1e-3 then F := (TotalLen * 0.5 - AcumLen) / SegLen else F := 0.5;
            MidX := (Pts[IdxP].X + (Pts[IdxP + 1].X - Pts[IdxP].X) * F) - MinX + Margem;
            MidY := (Pts[IdxP].Y + (Pts[IdxP + 1].Y - Pts[IdxP].Y) * F) - MinY + Margem;
            Break;
          end;
          AcumLen := AcumLen + SegLen;
        end;
        LW := Max(38.0, Length(Trim(Ar.Rotulo)) * 6.5 + 14.0);
        SL.Add(Format('  <rect x="%.1f" y="%.1f" width="%.1f" height="18" rx="4" fill="%s" stroke="%s" stroke-width="1"/>',
          [MidX - LW * 0.5, MidY - 9.0, LW, CorCard, CorSetaHex], FS));
        SL.Add(Format('  <text x="%.1f" y="%.1f" text-anchor="middle" font-family="Sans-serif" font-size="10" font-weight="bold" fill="%s">%s</text>',
          [MidX, MidY + 3.5, CorTexto, EscaparSVGComSobrescrito(Trim(Ar.Rotulo))], FS));
      end;
    end;

    // Nós (Setor, Função, Ator externo + Selos)
    for I := 0 to Caso.Organograma.Nos.Count - 1 do
    begin
      No := Caso.Organograma.Nos[I];
      X1 := No.X - MinX + Margem;
      Y1 := No.Y - MinY + Margem;
      if Trim(No.CorHex) <> '' then
        CorNoHex := Trim(No.CorHex)
      else
        CorNoHex := CorParaHex(CorTipoNoOrganograma(No.TipoNo, TemaEscuro));

      SL.Add(Format('  <g transform="translate(%.1f, %.1f)">', [X1, Y1], FS));
      case No.TipoNo of
        tnoSetor:
          begin
            Etiqueta := 'SETOR';
            SL.Add(Format('    <rect x="0" y="0" width="%.1f" height="%.1f" rx="6" ry="6" fill="%s" stroke="%s" stroke-width="1.8"/>',
              [No.Largura, No.Altura, CorCard, CorNoHex], FS));
            SL.Add(Format('    <rect x="0" y="0" width="%.1f" height="24" rx="6" ry="6" fill="%s"/>',
              [No.Largura, CorNoHex], FS));
            SL.Add(Format('    <rect x="0" y="16" width="%.1f" height="8" fill="%s"/>',
              [No.Largura, CorNoHex], FS));
            SL.Add(Format('    <text x="10" y="16" font-family="Sans-serif" font-size="10" font-weight="bold" fill="#FFFFFF">%s</text>',
              [Etiqueta]));
            SL.Add(Format('    <text x="10" y="42" font-family="Sans-serif" font-size="12" font-weight="bold" fill="%s">%s</text>',
              [CorTexto, EscaparSVGComSobrescrito(CortarUTF8Seguro(No.Titulo, 30))]));
            YCur := 58.0;
          end;

        tnoFuncao:
          begin
            Etiqueta := 'FUNÇÃO';
            SL.Add(Format('    <rect x="0" y="0" width="%.1f" height="%.1f" rx="14" ry="14" fill="%s" stroke="%s" stroke-width="1.8"/>',
              [No.Largura, No.Altura, CorCard, CorNoHex], FS));
            SL.Add(Format('    <rect x="4" y="10" width="5" height="%.1f" rx="2" fill="%s"/>',
              [Max(12.0, No.Altura - 20.0), CorNoHex], FS));
            SL.Add(Format('    <text x="16" y="18" font-family="Sans-serif" font-size="9.5" font-weight="bold" fill="%s">%s</text>',
              [CorNoHex, Etiqueta]));
            SL.Add(Format('    <text x="16" y="36" font-family="Sans-serif" font-size="12" font-weight="bold" fill="%s">%s</text>',
              [CorTexto, EscaparSVGComSobrescrito(CortarUTF8Seguro(No.Titulo, 28))]));
            YCur := 52.0;
          end;

        tnoAtorExterno:
          begin
            Etiqueta := 'ATOR EXTERNO';
            SL.Add(Format('    <rect x="0" y="0" width="%.1f" height="%.1f" rx="8" ry="8" fill="%s" stroke="%s" stroke-width="1.8" stroke-dasharray="6,4"/>',
              [No.Largura, No.Altura, CorCard, CorNoHex], FS));
            SL.Add(Format('    <text x="10" y="18" font-family="Sans-serif" font-size="9.5" font-weight="bold" fill="%s">%s</text>',
              [CorNoHex, Etiqueta]));
            SL.Add(Format('    <text x="10" y="36" font-family="Sans-serif" font-size="12" font-weight="bold" fill="%s">%s</text>',
              [CorTexto, EscaparSVGComSobrescrito(CortarUTF8Seguro(No.Titulo, 30))]));
            YCur := 52.0;
          end;
      else
        YCur := 52.0;
      end;

      if Trim(No.Descricao) <> '' then
      begin
        WrapTxt := QuebrarLinhasSimples(CortarUTF8Seguro(No.Descricao, 160), 28, 3);
        try
          for K := 0 to WrapTxt.Count - 1 do
          begin
            if YCur > No.Altura - 6.0 then Break;
            SL.Add(Format('    <text x="%d" y="%.1f" font-family="Sans-serif" font-size="10" fill="%s">%s</text>',
              [IfThen(No.TipoNo = tnoFuncao, 16, 10), YCur, CorTextoSec, EscaparSVGComSobrescrito(WrapTxt[K])], FS));
            YCur := YCur + 13.0;
          end;
        finally
          WrapTxt.Free;
        end;
      end;

      if No.Selo <> soNenhum then
      begin
        SeloTxt := RotuloSeloOrganogramaCurto(No.Selo);
        CorSeloHex := CorParaHex(CorSeloOrganograma(No.Selo, TemaEscuro));
        SeloW := Max(56.0, Length(SeloTxt) * 6.2 + 12.0);
        SL.Add(Format('    <rect x="%.1f" y="-10" width="%.1f" height="20" rx="10" fill="%s"/>',
          [No.Largura - SeloW - 4.0, SeloW, CorSeloHex], FS));
        SL.Add(Format('    <text x="%.1f" y="3.5" text-anchor="middle" font-family="Sans-serif" font-size="9.5" font-weight="bold" fill="#FFFFFF">%s</text>',
          [No.Largura - SeloW * 0.5 - 4.0, EscaparXML(SeloTxt)], FS));
      end;

      SL.Add('  </g>');
    end;

    SL.Add('</svg>');
    SalvarTextoUTF8(Caminho, UTF8String(SL.Text), False);
  finally
    SL.Free;
  end;
end;

procedure ExportarOrganogramaRaster(Caso: TCaso; const Caminho: string; Escala: Integer;
  TemaEscuro, ComoPNG: Boolean);
const
  MAX_DIM_RASTER = 8192.0;
var
  Esc, W, H: Integer;
  MinX, MinY, MaxX, MaxY, Margem, BaseW, BaseH, EscReal: Double;
  Bmp: TBitmap;
  IntfImg: TLazIntfImage;
  WriterPNG: TFPWriterPNG;
  WriterJPG: TFPWriterJPEG;
  VazioCache: array of TRotaOrganogramaCache;
begin
  if Caso = nil then
    raise Exception.Create('Nenhum caso ativo para exportar.');

  Esc := EnsureRange(Escala, 1, 4);
  CalcularLimitesOrganograma(Caso, MinX, MinY, MaxX, MaxY);
  Margem := 40.0;
  BaseW := Max(360.0, (MaxX - MinX) + 2 * Margem);
  BaseH := Max(240.0, (MaxY - MinY) + 2 * Margem);
  EscReal := Min(Double(Esc), Min(MAX_DIM_RASTER / BaseW, MAX_DIM_RASTER / BaseH));
  if EscReal < 0.15 then EscReal := 0.15;

  W := Max(360, Round(BaseW * EscReal));
  H := Max(240, Round(BaseH * EscReal));

  SetLength(VazioCache, 0);
  Bmp := TBitmap.Create;
  IntfImg := nil;
  WriterPNG := nil;
  WriterJPG := nil;
  try
    Bmp.SetSize(W, H);
    RenderizarOrganogramaEmCanvas(
      Bmp.Canvas, Caso,
      -MinX + Margem, -MinY + Margem, EscReal,
      TemaEscuro, False, 24, W, H,
      '', '', '', '', 10, VazioCache, False
    );
    IntfImg := Bmp.CreateIntfImage;
    if ComoPNG then
    begin
      WriterPNG := TFPWriterPNG.Create;
      IntfImg.SaveToFile(Caminho, WriterPNG);
    end
    else
    begin
      WriterJPG := TFPWriterJPEG.Create;
      WriterJPG.CompressionQuality := 92;
      IntfImg.SaveToFile(Caminho, WriterJPG);
    end;
  finally
    WriterJPG.Free;
    WriterPNG.Free;
    IntfImg.Free;
    Bmp.Free;
  end;
end;

procedure ExportarOrganogramaPNG(Caso: TCaso; const Caminho: string; Escala: Integer; TemaEscuro: Boolean);
begin
  ExportarOrganogramaRaster(Caso, Caminho, Escala, TemaEscuro, True);
end;

procedure ExportarOrganogramaJPG(Caso: TCaso; const Caminho: string; Escala: Integer; TemaEscuro: Boolean);
begin
  ExportarOrganogramaRaster(Caso, Caminho, Escala, TemaEscuro, False);
end;

{ --- Exportação gráfica do Quadro Livre (SVG / PNG / JPG) --- }

procedure CalcularLimitesQuadroLivre(Caso: TCaso; out MinX, MinY, MaxX, MaxY: Double);
var
  I: Integer;
  EMinX, EMinY, EMaxX, EMaxY: Double;
begin
  if (Caso = nil) or (Caso.QuadroLivre.Count = 0) then
  begin
    MinX := 0; MinY := 0; MaxX := 480; MaxY := 280;
    Exit;
  end;

  Caso.QuadroLivre[0].ObterRetanguloMundo(MinX, MinY, MaxX, MaxY);
  for I := 1 to Caso.QuadroLivre.Count - 1 do
  begin
    Caso.QuadroLivre[I].ObterRetanguloMundo(EMinX, EMinY, EMaxX, EMaxY);
    if EMinX < MinX then MinX := EMinX;
    if EMinY < MinY then MinY := EMinY;
    if EMaxX > MaxX then MaxX := EMaxX;
    if EMaxY > MaxY then MaxY := EMaxY;
  end;
end;

procedure ExportarQuadroLivreSVG(Caso: TCaso; const Caminho: string; TemaEscuro: Boolean);
type
  TIdxZ = record
    Idx, Z: Integer;
  end;
var
  SL, LinhasTxt: TStringList;
  MinX, MinY, MaxX, MaxY, W, H, Margem: Double;
  FS: TFormatSettings;
  Ordem: array of TIdxZ;
  Chave: TIdxZ;
  I, J, K, N, RotNorm, RaioC, Bril, Contr: Integer;
  El: TElementoQuadroLivre;
  RotaMundo: TPontoQuadroLivreArray;
  CorFundo, CorPadraoBorda, CorBorda, CorFill, CorTxt, CorSombra, PtsStr, ClipId, FltId, AttrClip, AttrFlt: string;
  X1, Y1, X2, Y2, RW, RH, CX, CY, Ang, CompPonta, Ax1, Ay1, Ax2, Ay2, MX, MY, LW, YCur: Double;
  CompTotal, Metade, Acum, SegLen, Frac: Double;
  VEsq, VTopo, VDir, VBase, FracW, FracH, FullX, FullY, FullW, FullH, FullCX, FullCY, ImgX, ImgY, ImgW, ImgH: Double;
  RadSVG, BrNorm, CVal, FatorC, Intercept: Double;
  TemCropSVG, PrecisaClip, PrecisaFiltro: Boolean;
begin
  if Caso = nil then
    raise Exception.Create('Nenhum caso ativo para exportar.');

  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';

  AtualizarConectoresVinculadosQL(Caso);
  CalcularLimitesQuadroLivre(Caso, MinX, MinY, MaxX, MaxY);
  Margem := 40.0;
  W := Max(420.0, (MaxX - MinX) + 2 * Margem);
  H := Max(260.0, (MaxY - MinY) + 2 * Margem);

  if TemaEscuro then
  begin
    CorFundo := '#1D2022';
    CorPadraoBorda := '#DCE4EA';
    CorSombra := '#12100E';
  end
  else
  begin
    CorFundo := '#FAF8F5';
    CorPadraoBorda := '#1E242A';
    CorSombra := '#DCD6CC';
  end;

  SetLength(Ordem, Caso.QuadroLivre.Count);
  for I := 0 to Caso.QuadroLivre.Count - 1 do
  begin
    Ordem[I].Idx := I;
    Ordem[I].Z := Caso.QuadroLivre[I].ZOrdem;
  end;
  for I := 1 to High(Ordem) do
  begin
    Chave := Ordem[I];
    J := I - 1;
    while (J >= 0) and (Ordem[J].Z > Chave.Z) do
    begin
      Ordem[J + 1] := Ordem[J];
      Dec(J);
    end;
    Ordem[J + 1] := Chave;
  end;

  SL := TStringList.Create;
  try
    SL.Add('<?xml version="1.0" encoding="UTF-8"?>');
    SL.Add(Format('<svg xmlns="http://www.w3.org/2000/svg" width="%.0f" height="%.0f" viewBox="0 0 %.1f %.1f">',
      [W, H, W, H], FS));
    SL.Add(Format('  <rect width="100%%" height="100%%" fill="%s"/>', [CorFundo]));

    for I := 0 to High(Ordem) do
    begin
      El := Caso.QuadroLivre[Ordem[I].Idx];
      if Trim(El.CorBordaHex) <> '' then CorBorda := NormalizarHexCorQL(El.CorBordaHex) else CorBorda := '';
      if CorBorda = '' then CorBorda := CorPadraoBorda;
      if Trim(El.CorFundoHex) <> '' then
      begin
        CorFill := NormalizarHexCorQL(El.CorFundoHex);
        if CorFill = '' then CorFill := 'none';
      end
      else
        CorFill := 'none';

      if CorFill <> 'none' then
        CorTxt := CorParaHex(CorTextoContraste(HexParaCor(CorFill, clWhite)))
      else
        CorTxt := CorBorda;

      case El.Tipo of
        teqRetangulo, teqPostIt:
          begin
            X1 := Min(El.X, El.X + El.Largura) - MinX + Margem;
            Y1 := Min(El.Y, El.Y + El.Altura) - MinY + Margem;
            RW := Abs(El.Largura);
            RH := Abs(El.Altura);
            if El.Tipo = teqPostIt then
            begin
              if CorFill = 'none' then
              begin
                CorFill := '#FFF59D';
                CorTxt := CorParaHex(CorTextoContraste(HexParaCor(CorFill, clYellow)));
              end;
              if Trim(El.CorBordaHex) = '' then
                CorBorda := CorParaHex(CorBordaDerivadaDeFundo(HexParaCor(CorFill, clYellow)));
              SL.Add(Format('  <rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="4" ry="4" fill="%s" opacity="0.55"/>',
                [X1 + 3.0, Y1 + 4.0, RW, RH, CorSombra], FS));
            end
            else if (CorFill <> 'none') and (Trim(El.CorBordaHex) = '') then
              CorBorda := CorParaHex(CorBordaDerivadaDeFundo(HexParaCor(CorFill, clWhite)));

            SL.Add(Format('  <rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%d" ry="%d" fill="%s" stroke="%s" stroke-width="%d"/>',
              [X1, Y1, RW, RH, IfThen(El.Tipo = teqPostIt, 4, 10), IfThen(El.Tipo = teqPostIt, 4, 10),
               EscaparXML(CorFill), EscaparXML(CorBorda), EnsureRange(El.Espessura, 1, 8)], FS));
            if Trim(El.Texto) <> '' then
            begin
              LinhasTxt := QuebrarLinhasSimples(El.Texto, Max(12, Round(RW / 7.5)), 8);
              try
                YCur := Y1 + (RH - LinhasTxt.Count * 15.0) * 0.5 + 12.0;
                for K := 0 to LinhasTxt.Count - 1 do
                begin
                  SL.Add(Format('  <text x="%.1f" y="%.1f" text-anchor="middle" font-family="Sans-serif" font-size="12" fill="%s">%s</text>',
                    [X1 + RW * 0.5, YCur, CorTxt, EscaparSVGComSobrescrito(LinhasTxt[K])], FS));
                  YCur := YCur + 15.0;
                end;
              finally
                LinhasTxt.Free;
              end;
            end;
          end;

        teqElipse:
          begin
            X1 := Min(El.X, El.X + El.Largura) - MinX + Margem;
            Y1 := Min(El.Y, El.Y + El.Altura) - MinY + Margem;
            RW := Abs(El.Largura);
            RH := Abs(El.Altura);
            CX := X1 + RW * 0.5;
            CY := Y1 + RH * 0.5;
            if (CorFill <> 'none') and (Trim(El.CorBordaHex) = '') then
              CorBorda := CorParaHex(CorBordaDerivadaDeFundo(HexParaCor(CorFill, clWhite)));
            SL.Add(Format('  <ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="%s" stroke="%s" stroke-width="%d"/>',
              [CX, CY, RW * 0.5, RH * 0.5, EscaparXML(CorFill), EscaparXML(CorBorda), EnsureRange(El.Espessura, 1, 8)], FS));
            if Trim(El.Texto) <> '' then
            begin
              LinhasTxt := QuebrarLinhasSimples(El.Texto, Max(10, Round(RW * 0.72 / 7.5)), 6);
              try
                YCur := CY - (LinhasTxt.Count * 15.0) * 0.5 + 11.0;
                for K := 0 to LinhasTxt.Count - 1 do
                begin
                  SL.Add(Format('  <text x="%.1f" y="%.1f" text-anchor="middle" font-family="Sans-serif" font-size="12" fill="%s">%s</text>',
                    [CX, YCur, CorTxt, EscaparSVGComSobrescrito(LinhasTxt[K])], FS));
                  YCur := YCur + 15.0;
                end;
              finally
                LinhasTxt.Free;
              end;
            end;
          end;

        teqSeta:
          begin
            CalcularRotaConectorMundo(El, RotaMundo);
            N := Length(RotaMundo);
            if N >= 2 then
            begin
              if N = 2 then
              begin
                X1 := RotaMundo[0].X - MinX + Margem;
                Y1 := RotaMundo[0].Y - MinY + Margem;
                X2 := RotaMundo[1].X - MinX + Margem;
                Y2 := RotaMundo[1].Y - MinY + Margem;
                SL.Add(Format('  <line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="%d" stroke-linecap="round"/>',
                  [X1, Y1, X2, Y2, EscaparXML(CorBorda), EnsureRange(El.Espessura, 1, 8)], FS));
              end
              else
              begin
                PtsStr := '';
                for K := 0 to N - 1 do
                begin
                  if PtsStr <> '' then PtsStr := PtsStr + ' ';
                  PtsStr := PtsStr + Format('%.1f,%.1f',
                    [RotaMundo[K].X - MinX + Margem, RotaMundo[K].Y - MinY + Margem], FS);
                end;
                SL.Add(Format('  <polyline points="%s" fill="none" stroke="%s" stroke-width="%d" stroke-linecap="round" stroke-linejoin="round"/>',
                  [PtsStr, EscaparXML(CorBorda), EnsureRange(El.Espessura, 1, 8)], FS));
              end;

              X1 := RotaMundo[N - 2].X - MinX + Margem;
              Y1 := RotaMundo[N - 2].Y - MinY + Margem;
              X2 := RotaMundo[N - 1].X - MinX + Margem;
              Y2 := RotaMundo[N - 1].Y - MinY + Margem;
              if Hypot(X2 - X1, Y2 - Y1) >= 2.0 then
              begin
                Ang := ArcTan2(Y2 - Y1, X2 - X1);
                CompPonta := 10.0 + El.Espessura * 1.5;
                Ax1 := X2 + Cos(Ang + Pi - 0.42) * CompPonta;
                Ay1 := Y2 + Sin(Ang + Pi - 0.42) * CompPonta;
                Ax2 := X2 + Cos(Ang + Pi + 0.42) * CompPonta;
                Ay2 := Y2 + Sin(Ang + Pi + 0.42) * CompPonta;
                SL.Add(Format('  <polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="%s"/>',
                  [X2, Y2, Ax1, Ay1, Ax2, Ay2, EscaparXML(CorBorda)], FS));
              end;

              if Trim(El.Texto) <> '' then
              begin
                CompTotal := 0.0;
                for K := 0 to N - 2 do
                  CompTotal := CompTotal + Hypot(RotaMundo[K + 1].X - RotaMundo[K].X, RotaMundo[K + 1].Y - RotaMundo[K].Y);
                Metade := CompTotal * 0.5;
                Acum := 0.0;
                MX := (RotaMundo[0].X + RotaMundo[N - 1].X) * 0.5 - MinX + Margem;
                MY := (RotaMundo[0].Y + RotaMundo[N - 1].Y) * 0.5 - MinY + Margem;
                for K := 0 to N - 2 do
                begin
                  SegLen := Hypot(RotaMundo[K + 1].X - RotaMundo[K].X, RotaMundo[K + 1].Y - RotaMundo[K].Y);
                  if (SegLen > 0.1) and (Acum + SegLen >= Metade) then
                  begin
                    Frac := (Metade - Acum) / SegLen;
                    MX := (RotaMundo[K].X + (RotaMundo[K + 1].X - RotaMundo[K].X) * Frac) - MinX + Margem;
                    MY := (RotaMundo[K].Y + (RotaMundo[K + 1].Y - RotaMundo[K].Y) * Frac) - MinY + Margem;
                    Break;
                  end;
                  Acum := Acum + SegLen;
                end;
                MY := MY - 12.0;
                LW := Max(36.0, Length(Trim(El.Texto)) * 6.8 + 14.0);
                SL.Add(Format('  <rect x="%.1f" y="%.1f" width="%.1f" height="19" rx="5" fill="%s" stroke="%s" stroke-width="1"/>',
                  [MX - LW * 0.5, MY - 9.5, LW, CorFundo, EscaparXML(CorBorda)], FS));
                SL.Add(Format('  <text x="%.1f" y="%.1f" text-anchor="middle" font-family="Sans-serif" font-size="11" fill="%s">%s</text>',
                  [MX, MY + 4.0, EscaparXML(CorBorda), EscaparSVGComSobrescrito(Trim(El.Texto))], FS));
              end;
            end;
          end;

        teqTexto:
          begin
            X1 := Min(El.X, El.X + El.Largura) - MinX + Margem;
            Y1 := Min(El.Y, El.Y + El.Altura) - MinY + Margem;
            RW := Abs(El.Largura);
            RH := Abs(El.Altura);
            if CorFill <> 'none' then
            begin
              if Trim(El.CorBordaHex) <> '' then
                SL.Add(Format('  <rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="6" fill="%s" stroke="%s" stroke-width="%d"/>',
                  [X1, Y1, RW, RH, EscaparXML(CorFill), EscaparXML(CorBorda), EnsureRange(El.Espessura, 1, 8)], FS))
              else
                SL.Add(Format('  <rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="6" fill="%s"/>',
                  [X1, Y1, RW, RH, EscaparXML(CorFill)], FS));
            end;
            if Trim(El.Texto) <> '' then
            begin
              LinhasTxt := TStringList.Create;
              try
                LinhasTxt.Text := El.Texto;
                YCur := Y1 + 17.0;
                for K := 0 to LinhasTxt.Count - 1 do
                begin
                  SL.Add(Format('  <text x="%.1f" y="%.1f" font-family="Sans-serif" font-size="13" fill="%s">%s</text>',
                    [X1 + 6.0, YCur, CorTxt, EscaparSVGComSobrescrito(LinhasTxt[K])], FS));
                  YCur := YCur + 17.0;
                end;
              finally
                LinhasTxt.Free;
              end;
            end;
          end;

        teqTracoLivre:
          begin
            if Length(El.Pontos) = 1 then
            begin
              X1 := El.X + El.Pontos[0].X - MinX + Margem;
              Y1 := El.Y + El.Pontos[0].Y - MinY + Margem;
              SL.Add(Format('  <circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>',
                [X1, Y1, Max(1.5, El.Espessura * 0.6), EscaparXML(CorBorda)], FS));
            end
            else if Length(El.Pontos) >= 2 then
            begin
              PtsStr := '';
              for K := 0 to High(El.Pontos) do
              begin
                X1 := El.X + El.Pontos[K].X - MinX + Margem;
                Y1 := El.Y + El.Pontos[K].Y - MinY + Margem;
                if PtsStr <> '' then PtsStr := PtsStr + ' ';
                PtsStr := PtsStr + Format('%.1f,%.1f', [X1, Y1], FS);
              end;
              SL.Add(Format('  <polyline points="%s" fill="none" stroke="%s" stroke-width="%d" stroke-linecap="round" stroke-linejoin="round"/>',
                [PtsStr, EscaparXML(CorBorda), EnsureRange(El.Espessura, 1, 8)], FS));
            end;
          end;

        teqImagem:
          begin
            X1 := Min(El.X, El.X + El.Largura) - MinX + Margem;
            Y1 := Min(El.Y, El.Y + El.Altura) - MinY + Margem;
            RW := Abs(El.Largura);
            RH := Abs(El.Altura);
            CX := X1 + RW * 0.5;
            CY := Y1 + RH * 0.5;
            RotNorm := ((El.RotacaoGraus mod 360) + 360) mod 360;
            RaioC := EnsureRange(El.RaioCanto, 0, 50);
            Bril := EnsureRange(El.Brilho, -100, 100);
            Contr := EnsureRange(El.Contraste, -100, 100);

            CropBaseParaVisualQL(
              El.CropEsq, El.CropTopo, El.CropDir, El.CropBase,
              RotNorm, El.EspelharH, El.EspelharV,
              VEsq, VTopo, VDir, VBase
            );
            TemCropSVG := (VEsq > 0.0001) or (VTopo > 0.0001) or (VDir > 0.0001) or (VBase > 0.0001);
            PrecisaClip := TemCropSVG or (RaioC > 0);
            PrecisaFiltro := (Bril <> 0) or (Contr <> 0);

            if El.ImagemBase64 <> '' then
            begin
              PtsStr := Trim(El.ImagemMime);
              if PtsStr = '' then PtsStr := 'image/png';

              AttrClip := '';
              AttrFlt := '';
              if PrecisaClip or PrecisaFiltro then
              begin
                SL.Add('  <defs>');
                if PrecisaClip then
                begin
                  ClipId := Format('clip-img-%d', [I]);
                  AttrClip := Format(' clip-path="url(#%s)"', [ClipId]);
                  SL.Add(Format('    <clipPath id="%s">', [ClipId]));
                  if RaioC >= 50 then
                    SL.Add(Format('      <ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f"/>',
                      [CX, CY, RW * 0.5, RH * 0.5], FS))
                  else if RaioC > 0 then
                  begin
                    RadSVG := Min(RW, RH) * (RaioC / 100.0);
                    SL.Add(Format('      <rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f" ry="%.1f"/>',
                      [X1, Y1, RW, RH, RadSVG, RadSVG], FS));
                  end
                  else
                    SL.Add(Format('      <rect x="%.1f" y="%.1f" width="%.1f" height="%.1f"/>',
                      [X1, Y1, RW, RH], FS));
                  SL.Add('    </clipPath>');
                end;
                if PrecisaFiltro then
                begin
                  FltId := Format('flt-img-%d', [I]);
                  AttrFlt := Format(' filter="url(#%s)"', [FltId]);
                  BrNorm := (Bril * 2.0) / 255.0;
                  CVal := Contr * 2.55;
                  FatorC := (259.0 * (CVal + 255.0)) / (255.0 * (259.0 - CVal));
                  Intercept := FatorC * (BrNorm - 0.5) + 0.5;
                  SL.Add(Format('    <filter id="%s"><feComponentTransfer>', [FltId]));
                  SL.Add(Format('      <feFuncR type="linear" slope="%.4f" intercept="%.4f"/>', [FatorC, Intercept], FS));
                  SL.Add(Format('      <feFuncG type="linear" slope="%.4f" intercept="%.4f"/>', [FatorC, Intercept], FS));
                  SL.Add(Format('      <feFuncB type="linear" slope="%.4f" intercept="%.4f"/>', [FatorC, Intercept], FS));
                  SL.Add('    </feComponentTransfer></filter>');
                end;
                SL.Add('  </defs>');
              end;

              FracW := Max(0.05, 1.0 - VEsq - VDir);
              FracH := Max(0.05, 1.0 - VTopo - VBase);
              FullW := RW / FracW;
              FullH := RH / FracH;
              FullX := X1 - VEsq * FullW;
              FullY := Y1 - VTopo * FullH;
              FullCX := FullX + FullW * 0.5;
              FullCY := FullY + FullH * 0.5;
              if (RotNorm = 90) or (RotNorm = 270) then
              begin
                ImgW := FullH;
                ImgH := FullW;
              end
              else
              begin
                ImgW := FullW;
                ImgH := FullH;
              end;
              ImgX := FullCX - ImgW * 0.5;
              ImgY := FullCY - ImgH * 0.5;

              SL.Add(Format('  <g%s opacity="%.2f">',
                [AttrClip, EnsureRange(El.Opacidade, 0, 100) / 100.0], FS));
              SL.Add(Format('    <g transform="translate(%.1f,%.1f) rotate(%d) scale(%d,%d) translate(%.1f,%.1f)"%s>',
                [FullCX, FullCY, RotNorm,
                 IfThen(El.EspelharH, -1, 1), IfThen(El.EspelharV, -1, 1),
                 -FullCX, -FullCY, AttrFlt], FS));
              SL.Add(Format('      <image x="%.1f" y="%.1f" width="%.1f" height="%.1f" preserveAspectRatio="none" href="data:%s;base64,%s"/>',
                [ImgX, ImgY, ImgW, ImgH, EscaparXML(PtsStr), El.ImagemBase64], FS));
              SL.Add('    </g>');
              SL.Add('  </g>');
            end;

            if Trim(El.CorBordaHex) <> '' then
            begin
              if RaioC >= 50 then
                SL.Add(Format('  <ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="none" stroke="%s" stroke-width="%d"/>',
                  [CX, CY, RW * 0.5, RH * 0.5, EscaparXML(CorBorda), EnsureRange(El.Espessura, 1, 8)], FS))
              else if RaioC > 0 then
              begin
                RadSVG := Min(RW, RH) * (RaioC / 100.0);
                SL.Add(Format('  <rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f" ry="%.1f" fill="none" stroke="%s" stroke-width="%d"/>',
                  [X1, Y1, RW, RH, RadSVG, RadSVG, EscaparXML(CorBorda), EnsureRange(El.Espessura, 1, 8)], FS));
              end
              else
                SL.Add(Format('  <rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="none" stroke="%s" stroke-width="%d"/>',
                  [X1, Y1, RW, RH, EscaparXML(CorBorda), EnsureRange(El.Espessura, 1, 8)], FS));
            end;
          end;
      end;
    end;

    SL.Add('</svg>');
    SalvarTextoUTF8(Caminho, UTF8String(SL.Text), False);
  finally
    SL.Free;
  end;
end;

procedure ExportarQuadroLivreRaster(Caso: TCaso; const Caminho: string; Escala: Integer;
  TemaEscuro, ComoPNG, FundoTransparente, FundoBranco: Boolean);
const
  MAX_DIM_RASTER = 8192.0;
var
  Esc, W, H, X, Y, DR, DG, DB, Diff, Alpha8, R8, G8, B8: Integer;
  MinX, MinY, MaxX, MaxY, Margem, BaseW, BaseH, EscReal: Double;
  BmpPreto, BmpBranco: TBitmap;
  ImgPreto, ImgBranco, OutImg: TLazIntfImage;
  RawDesc: TRawImageDescription;
  C0, C1, COut: TFPColor;
  WriterPNG: TFPWriterPNG;
  WriterJPG: TFPWriterJPEG;
  CacheImg: TCacheImagensQL;
  CorOverride: TColor;
begin
  if Caso = nil then
    raise Exception.Create('Nenhum caso ativo para exportar.');

  Esc := EnsureRange(Escala, 1, 4);
  AtualizarConectoresVinculadosQL(Caso);
  CalcularLimitesQuadroLivre(Caso, MinX, MinY, MaxX, MaxY);
  Margem := 40.0;
  BaseW := Max(360.0, (MaxX - MinX) + 2 * Margem);
  BaseH := Max(240.0, (MaxY - MinY) + 2 * Margem);
  EscReal := Min(Double(Esc), Min(MAX_DIM_RASTER / BaseW, MAX_DIM_RASTER / BaseH));
  if EscReal < 0.15 then EscReal := 0.15;

  W := Max(360, Round(BaseW * EscReal));
  H := Max(240, Round(BaseH * EscReal));

  CacheImg := TCacheImagensQL.Create;
  BmpPreto := nil;
  BmpBranco := nil;
  ImgPreto := nil;
  ImgBranco := nil;
  OutImg := nil;
  WriterPNG := nil;
  WriterJPG := nil;
  try
    if ComoPNG and FundoTransparente then
    begin
      // Composição em 2 passes (fundo preto + fundo branco) para recuperar canal alpha exato de 8 bits
      BmpPreto := TBitmap.Create;
      BmpPreto.SetSize(W, H);
      RenderizarQuadroLivreEmCanvas(
        BmpPreto.Canvas, Caso,
        -MinX + Margem, -MinY + Margem, EscReal,
        TemaEscuro, False, 20, W, H,
        '', '', 10, nil, '', '', ancNenhuma, nil, CacheImg, clBlack
      );

      BmpBranco := TBitmap.Create;
      BmpBranco.SetSize(W, H);
      RenderizarQuadroLivreEmCanvas(
        BmpBranco.Canvas, Caso,
        -MinX + Margem, -MinY + Margem, EscReal,
        TemaEscuro, False, 20, W, H,
        '', '', 10, nil, '', '', ancNenhuma, nil, CacheImg, clWhite
      );

      ImgPreto := BmpPreto.CreateIntfImage;
      ImgBranco := BmpBranco.CreateIntfImage;

      RawDesc.Init_BPP32_B8G8R8A8_BIO_TTB(W, H);
      OutImg := TLazIntfImage.Create(W, H);
      OutImg.DataDescription := RawDesc;
      OutImg.CreateData;

      for Y := 0 to H - 1 do
      begin
        for X := 0 to W - 1 do
        begin
          C0 := ImgPreto.Colors[X, Y];
          C1 := ImgBranco.Colors[X, Y];
          DR := Integer(C1.red shr 8) - Integer(C0.red shr 8);
          DG := Integer(C1.green shr 8) - Integer(C0.green shr 8);
          DB := Integer(C1.blue shr 8) - Integer(C0.blue shr 8);
          Diff := EnsureRange((DR + DG + DB + 1) div 3, 0, 255);
          Alpha8 := 255 - Diff;
          if Alpha8 <= 0 then
          begin
            COut.red := 0;
            COut.green := 0;
            COut.blue := 0;
            COut.alpha := 0;
          end
          else if Alpha8 >= 255 then
          begin
            COut.red := C0.red;
            COut.green := C0.green;
            COut.blue := C0.blue;
            COut.alpha := $FFFF;
          end
          else
          begin
            R8 := EnsureRange(Round((C0.red shr 8) * 255.0 / Alpha8), 0, 255);
            G8 := EnsureRange(Round((C0.green shr 8) * 255.0 / Alpha8), 0, 255);
            B8 := EnsureRange(Round((C0.blue shr 8) * 255.0 / Alpha8), 0, 255);
            COut.red := Word(R8 * 257);
            COut.green := Word(G8 * 257);
            COut.blue := Word(B8 * 257);
            COut.alpha := Word(Alpha8 * 257);
          end;
          OutImg.Colors[X, Y] := COut;
        end;
      end;

      WriterPNG := TFPWriterPNG.Create;
      WriterPNG.UseAlpha := True;
      OutImg.SaveToFile(Caminho, WriterPNG);
    end
    else
    begin
      if FundoBranco then
        CorOverride := clWhite
      else
        CorOverride := clNone;

      BmpPreto := TBitmap.Create;
      BmpPreto.SetSize(W, H);
      RenderizarQuadroLivreEmCanvas(
        BmpPreto.Canvas, Caso,
        -MinX + Margem, -MinY + Margem, EscReal,
        TemaEscuro, False, 20, W, H,
        '', '', 10, nil, '', '', ancNenhuma, nil, CacheImg, CorOverride
      );
      ImgPreto := BmpPreto.CreateIntfImage;
      if ComoPNG then
      begin
        WriterPNG := TFPWriterPNG.Create;
        WriterPNG.UseAlpha := False;
        ImgPreto.SaveToFile(Caminho, WriterPNG);
      end
      else
      begin
        WriterJPG := TFPWriterJPEG.Create;
        WriterJPG.CompressionQuality := 95;
        ImgPreto.SaveToFile(Caminho, WriterJPG);
      end;
    end;
  finally
    WriterJPG.Free;
    WriterPNG.Free;
    OutImg.Free;
    ImgBranco.Free;
    ImgPreto.Free;
    BmpBranco.Free;
    BmpPreto.Free;
    CacheImg.Free;
  end;
end;

procedure ExportarQuadroLivrePNG(Caso: TCaso; const Caminho: string; Escala: Integer;
  TemaEscuro: Boolean; FundoTransparente: Boolean; FundoBranco: Boolean);
begin
  ExportarQuadroLivreRaster(Caso, Caminho, Escala, TemaEscuro, True, FundoTransparente, FundoBranco);
end;

procedure ExportarQuadroLivreJPG(Caso: TCaso; const Caminho: string; Escala: Integer;
  TemaEscuro: Boolean; FundoBranco: Boolean);
begin
  ExportarQuadroLivreRaster(Caso, Caminho, Escala, TemaEscuro, False, False, FundoBranco);
end;

procedure ExportarQuadroLivrePDF(Caso: TCaso; const Caminho: string; TemaEscuro: Boolean;
  const Titulo: string);
const
  MAX_DIM_PDF_RASTER = 4096.0;
var
  Doc: TPDFDocument;
  Sec: TPDFSection;
  Page: TPDFPage;
  PaperRec: TPDFPaper;
  TituloFinal: string;
  MinX, MinY, MaxX, MaxY, MargemMundo, BaseW, BaseH, EscReal: Double;
  MargemPag, AreaW, AreaH, PagW, PagH: Double;
  W, H, ImgIdx: Integer;
  CorFundoPag: TARGBColor;
  Bmp: TBitmap;
  IntfImg: TLazIntfImage;
  WriterPNG: TFPWriterPNG;
  MS: TMemoryStream;
  CacheImg: TCacheImagensQL;
begin
  if Caso = nil then
    raise Exception.Create('Nenhum quadro branco ativo para exportar.');

  AtualizarConectoresVinculadosQL(Caso);
  CalcularLimitesQuadroLivre(Caso, MinX, MinY, MaxX, MaxY);
  MargemMundo := 36.0;
  BaseW := Max(360.0, (MaxX - MinX) + 2 * MargemMundo);
  BaseH := Max(240.0, (MaxY - MinY) + 2 * MargemMundo);

  // Página ajustada à proporção real do conteúdo com margem de respiro
  MargemPag := 12.0;
  if BaseW >= BaseH then
  begin
    AreaW := 260.0;
    AreaH := Max(70.0, AreaW * (BaseH / BaseW));
  end
  else
  begin
    AreaH := 260.0;
    AreaW := Max(70.0, AreaH * (BaseW / BaseH));
  end;
  PagW := AreaW + 2.0 * MargemPag;
  PagH := AreaH + 2.0 * MargemPag;

  EscReal := Min(2.0, Min(MAX_DIM_PDF_RASTER / BaseW, MAX_DIM_PDF_RASTER / BaseH));
  if EscReal < 0.25 then EscReal := 0.25;
  W := Max(360, Round(BaseW * EscReal));
  H := Max(240, Round(BaseH * EscReal));

  if TemaEscuro then
    CorFundoPag := $1D2022
  else
    CorFundoPag := $FAF8F5;

  TituloFinal := Trim(Titulo);
  if TituloFinal = '' then
    TituloFinal := 'Quadro Branco — BFA';

  CacheImg := TCacheImagensQL.Create;
  Bmp := TBitmap.Create;
  IntfImg := nil;
  WriterPNG := nil;
  MS := TMemoryStream.Create;
  Doc := TPDFDocument.Create(nil);
  try
    Bmp.SetSize(W, H);
    RenderizarQuadroLivreEmCanvas(
      Bmp.Canvas, Caso,
      -MinX + MargemMundo, -MinY + MargemMundo, EscReal,
      TemaEscuro, False, 20, W, H,
      '', '', 10, nil, '', '', ancNenhuma, nil, CacheImg
    );
    IntfImg := Bmp.CreateIntfImage;
    WriterPNG := TFPWriterPNG.Create;
    WriterPNG.UseAlpha := False;
    IntfImg.SaveToStream(MS, WriterPNG);
    MS.Position := 0;

    Doc.Options := [poPageOriginAtTop, poNoEmbeddedFonts];
    Doc.Infos.Title := TituloFinal;
    Doc.Infos.Author := 'BFA (Análise Funcional do Comportamento)';
    Doc.Infos.CreationDate := Now;
    Doc.StartDocument;

    Sec := Doc.Sections.AddSection;
    Page := Doc.Pages.AddPage;
    Page.UnitOfMeasure := uomMillimeters;
    Page.PaperType := ptCustom;
    PaperRec := Page.Paper;
    PaperRec.W := Max(100, Round(PagW * 72.0 / 25.4));
    PaperRec.H := Max(100, Round(PagH * 72.0 / 25.4));
    Page.Paper := PaperRec;
    Sec.AddPage(Page);

    // Fundo da página com margem de respiro
    Page.SetColor(CorFundoPag, False);
    Page.DrawRect(0, PagH, PagW, PagH, 0, True, False);

    // Embute a renderização de alta nitidez (incluindo post-its, formas, textos, traços, conectores e imagens)
    ImgIdx := Doc.Images.AddFromStream(MS, TFPReaderPNG, False);
    Page.DrawImage(MargemPag, MargemPag + AreaH, AreaW, AreaH, ImgIdx);

    Doc.SaveToFile(Caminho);
  finally
    Doc.Free;
    MS.Free;
    WriterPNG.Free;
    IntfImg.Free;
    Bmp.Free;
    CacheImg.Free;
  end;
end;

end.
