unit uAnalises;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils, uModelo;

const
  AVISO_CLINICO_DESCRITIVO =
    'Aviso clínico: os padrões abaixo são apenas contagens descritivas dos registros inseridos e NÃO constituem prova experimental de relação funcional.';

type
  TItemFrequencia = record
    Texto: string;
    Contagem: Integer;
    OcorrenciasLinhas: Integer;
    Percentual: Double;
    Referencias: string;
  end;
  TItemFrequenciaArray = array of TItemFrequencia;

  TComparacaoFase = record
    Fase: string;
    TotalLinhas: Integer;
    TotalContagem: Integer;
    DistribuicaoFuncoes: string;
    DistribuicaoComportamentos: string;
  end;
  TComparacaoFaseArray = array of TComparacaoFase;

  TLacunaRegistro = record
    DataInicio: string;
    DataFim: string;
    DiasSemRegistro: Integer;
  end;
  TLacunaRegistroArray = array of TLacunaRegistro;

function AntecedentesFrequentes(Caso: TCaso; Limite: Integer = 10): TItemFrequenciaArray;
function CadeiasRepetidas(Caso: TCaso; Limite: Integer = 10): TItemFrequenciaArray;
function ComparacaoEntreFases(Caso: TCaso): TComparacaoFaseArray;
function LacunasDeRegistro(Caso: TCaso; DiasMinimos: Integer = 7): TLacunaRegistroArray;
procedure PreencherResumoAnalises(Caso: TCaso; Saida: TStrings);
function TentarConverterData(const S: string; out Dt: TDateTime): Boolean;

implementation

uses
  DateUtils, Math, StrUtils;

type
  TAcumulador = class
  public
    TextoOriginal: string;
    Contagem: Integer;
    OcorrenciasLinhas: Integer;
    Refs: TStringList;
    constructor Create(const ATexto: string);
    destructor Destroy; override;
    procedure AdicionarRef(NumeroCurto: Integer);
  end;

constructor TAcumulador.Create(const ATexto: string);
begin
  inherited Create;
  TextoOriginal := ATexto;
  Contagem := 0;
  OcorrenciasLinhas := 0;
  Refs := TStringList.Create;
end;

destructor TAcumulador.Destroy;
begin
  Refs.Free;
  inherited Destroy;
end;

procedure TAcumulador.AdicionarRef(NumeroCurto: Integer);
var
  Tag: string;
begin
  Tag := '#' + IntToStr(NumeroCurto);
  if Refs.IndexOf(Tag) < 0 then
    Refs.Add(Tag);
end;

function NormalizarChave(const S: string): string;
begin
  Result := LowerCase(Trim(S));
  while Pos('  ', Result) > 0 do
    Result := StringReplace(Result, '  ', ' ', [rfReplaceAll]);
end;

function JuntarRefs(SL: TStringList): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to SL.Count - 1 do
  begin
    if I > 0 then Result := Result + ', ';
    Result := Result + SL[I];
  end;
end;

procedure OrdenarItensFrequencia(var Arr: TItemFrequenciaArray);
var
  I, J: Integer;
  Tmp: TItemFrequencia;
begin
  for I := 0 to High(Arr) - 1 do
    for J := I + 1 to High(Arr) do
      if (Arr[J].Contagem > Arr[I].Contagem) or
         ((Arr[J].Contagem = Arr[I].Contagem) and (Arr[J].OcorrenciasLinhas > Arr[I].OcorrenciasLinhas)) then
      begin
        Tmp := Arr[I];
        Arr[I] := Arr[J];
        Arr[J] := Tmp;
      end;
end;

function AntecedentesFrequentes(Caso: TCaso; Limite: Integer): TItemFrequenciaArray;
var
  Mapa: TStringList;
  I, Idx, TotalPeso, Peso, Qtd: Integer;
  Chave, Texto: string;
  Ac: TAcumulador;
begin
  Result := nil;
  if (Caso = nil) or (Caso.Linhas.Count = 0) then Exit;

  Mapa := TStringList.Create;
  Mapa.CaseSensitive := False;
  Mapa.OwnsObjects := True;
  TotalPeso := 0;
  try
    for I := 0 to Caso.Linhas.Count - 1 do
    begin
      Texto := Trim(Caso.Linhas[I].Antecedente);
      if Texto = '' then Continue;
      Chave := NormalizarChave(Texto);
      Peso := Max(1, Caso.Linhas[I].Contagem);
      Inc(TotalPeso, Peso);

      Idx := Mapa.IndexOf(Chave);
      if Idx < 0 then
      begin
        Ac := TAcumulador.Create(Texto);
        Mapa.AddObject(Chave, Ac);
      end
      else
        Ac := TAcumulador(Mapa.Objects[Idx]);

      Inc(Ac.Contagem, Peso);
      Inc(Ac.OcorrenciasLinhas);
      Ac.AdicionarRef(Caso.Linhas[I].NumeroCurto);
    end;

    SetLength(Result, Mapa.Count);
    for I := 0 to Mapa.Count - 1 do
    begin
      Ac := TAcumulador(Mapa.Objects[I]);
      Result[I].Texto := Ac.TextoOriginal;
      Result[I].Contagem := Ac.Contagem;
      Result[I].OcorrenciasLinhas := Ac.OcorrenciasLinhas;
      if TotalPeso > 0 then
        Result[I].Percentual := (Ac.Contagem * 100.0) / TotalPeso
      else
        Result[I].Percentual := 0.0;
      Result[I].Referencias := JuntarRefs(Ac.Refs);
    end;

    OrdenarItensFrequencia(Result);
    if (Limite > 0) and (Length(Result) > Limite) then
    begin
      Qtd := Limite;
      SetLength(Result, Qtd);
    end;
  finally
    Mapa.Free;
  end;
end;

function CadeiasRepetidas(Caso: TCaso; Limite: Integer): TItemFrequenciaArray;
var
  Mapa: TStringList;
  I, J, Idx, Peso, TotalCont: Integer;
  L, Dest: TLinha;
  Assinatura, Chave, TextoExib: string;
  Ac: TAcumulador;
  ListaFiltrada: TItemFrequenciaArray;
  N: Integer;
begin
  Result := nil;
  if (Caso = nil) or (Caso.Linhas.Count = 0) then Exit;

  Mapa := TStringList.Create;
  Mapa.CaseSensitive := False;
  Mapa.OwnsObjects := True;
  TotalCont := 0;
  try
    // 1) Padrões repetidos de A -> R -> C (Função)
    for I := 0 to Caso.Linhas.Count - 1 do
    begin
      L := Caso.Linhas[I];
      if (Trim(L.Antecedente) = '') and (Trim(L.Resposta) = '') and (Trim(L.Consequencia) = '') then
        Continue;
      Peso := Max(1, L.Contagem);
      Inc(TotalCont, Peso);

      TextoExib := Trim(L.Antecedente) + ' → ' + Trim(L.Resposta) + ' → ' + Trim(L.Consequencia);
      if Trim(L.Funcao) <> '' then
        TextoExib := TextoExib + ' [' + Trim(L.Funcao) + ']';
      Chave := 'arc|' + NormalizarChave(TextoExib);

      Idx := Mapa.IndexOf(Chave);
      if Idx < 0 then
      begin
        Ac := TAcumulador.Create(TextoExib);
        Mapa.AddObject(Chave, Ac);
      end
      else
        Ac := TAcumulador(Mapa.Objects[Idx]);

      Inc(Ac.Contagem, Peso);
      Inc(Ac.OcorrenciasLinhas);
      Ac.AdicionarRef(L.NumeroCurto);
    end;

    // 2) Transições ligadas (LigaSeA) entre contingências
    for I := 0 to Caso.Linhas.Count - 1 do
    begin
      L := Caso.Linhas[I];
      for J := 0 to L.LigaSeA.Count - 1 do
      begin
        Dest := Caso.BuscarLinhaPorId(L.LigaSeA[J]);
        if Dest = nil then Continue;

        Assinatura := Format('[Cadeia ligada] %s (%s) ⇒ %s (%s)', [
          IfThen(Trim(L.Resposta) <> '', Trim(L.Resposta), '#' + IntToStr(L.NumeroCurto)),
          IfThen(Trim(L.Funcao) <> '', Trim(L.Funcao), '?'),
          IfThen(Trim(Dest.Resposta) <> '', Trim(Dest.Resposta), '#' + IntToStr(Dest.NumeroCurto)),
          IfThen(Trim(Dest.Funcao) <> '', Trim(Dest.Funcao), '?')
        ]);
        Chave := 'link|' + NormalizarChave(Assinatura);

        Idx := Mapa.IndexOf(Chave);
        if Idx < 0 then
        begin
          Ac := TAcumulador.Create(Assinatura);
          Mapa.AddObject(Chave, Ac);
        end
        else
          Ac := TAcumulador(Mapa.Objects[Idx]);

        Inc(Ac.Contagem, 1);
        Inc(Ac.OcorrenciasLinhas, 1);
        Ac.AdicionarRef(L.NumeroCurto);
        Ac.AdicionarRef(Dest.NumeroCurto);
      end;
    end;

    ListaFiltrada := nil;
    N := 0;
    for I := 0 to Mapa.Count - 1 do
    begin
      Ac := TAcumulador(Mapa.Objects[I]);
      // Considera cadeia repetida se aparece em >= 2 ocorrências ou contagem >= 2, ou se é cadeia ligada explícita
      if (Ac.Contagem >= 2) or (Ac.OcorrenciasLinhas >= 2) or (Pos('link|', Mapa[I]) = 1) then
      begin
        SetLength(ListaFiltrada, N + 1);
        ListaFiltrada[N].Texto := Ac.TextoOriginal;
        ListaFiltrada[N].Contagem := Ac.Contagem;
        ListaFiltrada[N].OcorrenciasLinhas := Ac.OcorrenciasLinhas;
        if TotalCont > 0 then
          ListaFiltrada[N].Percentual := (Ac.Contagem * 100.0) / TotalCont
        else
          ListaFiltrada[N].Percentual := 0.0;
        ListaFiltrada[N].Referencias := JuntarRefs(Ac.Refs);
        Inc(N);
      end;
    end;

    OrdenarItensFrequencia(ListaFiltrada);
    if (Limite > 0) and (Length(ListaFiltrada) > Limite) then
      SetLength(ListaFiltrada, Limite);
    Result := ListaFiltrada;
  finally
    Mapa.Free;
  end;
end;

function ContarMapaParaTexto(Mapa: TStringList): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to Mapa.Count - 1 do
  begin
    if I > 0 then Result := Result + '; ';
    Result := Result + Mapa[I] + '=' + IntToStr(PtrInt(Mapa.Objects[I]));
  end;
  if Result = '' then
    Result := '(nenhum)';
end;

procedure IncrementarMapaContagem(Mapa: TStringList; const Chave: string; Delta: Integer);
var
  Idx: Integer;
  Atual: PtrInt;
  K: string;
begin
  K := Trim(Chave);
  if K = '' then K := '(sem definição)';
  Idx := Mapa.IndexOf(K);
  if Idx < 0 then
    Mapa.AddObject(K, TObject(PtrInt(Delta)))
  else
  begin
    Atual := PtrInt(Mapa.Objects[Idx]);
    Mapa.Objects[Idx] := TObject(Atual + Delta);
  end;
end;

function ComparacaoEntreFases(Caso: TCaso): TComparacaoFaseArray;
var
  Fases: TStringList;
  I, J, Peso: Integer;
  NomeFase, NomeComp, NomeFunc: string;
  L: TLinha;
  Comp: TComportamento;
  MapaFunc, MapaComp: TStringList;
begin
  Result := nil;
  if (Caso = nil) or (Caso.Linhas.Count = 0) then Exit;

  Fases := TStringList.Create;
  Fases.CaseSensitive := False;
  try
    for I := 0 to Caso.Linhas.Count - 1 do
    begin
      NomeFase := Trim(Caso.Linhas[I].Fase);
      if NomeFase = '' then NomeFase := '(Sem fase)';
      if Fases.IndexOf(NomeFase) < 0 then
        Fases.Add(NomeFase);
    end;

    SetLength(Result, Fases.Count);
    for I := 0 to Fases.Count - 1 do
    begin
      Result[I].Fase := Fases[I];
      Result[I].TotalLinhas := 0;
      Result[I].TotalContagem := 0;

      MapaFunc := TStringList.Create;
      MapaComp := TStringList.Create;
      try
        MapaFunc.CaseSensitive := False;
        MapaComp.CaseSensitive := False;

        for J := 0 to Caso.Linhas.Count - 1 do
        begin
          L := Caso.Linhas[J];
          NomeFase := Trim(L.Fase);
          if NomeFase = '' then NomeFase := '(Sem fase)';
          if not SameText(NomeFase, Fases[I]) then Continue;

          Peso := Max(1, L.Contagem);
          Inc(Result[I].TotalLinhas);
          Inc(Result[I].TotalContagem, Peso);

          NomeFunc := Trim(L.Funcao);
          if NomeFunc = '' then NomeFunc := '(sem função)';
          IncrementarMapaContagem(MapaFunc, NomeFunc, Peso);

          Comp := Caso.BuscarComportamentoPorId(L.ComportamentoId);
          if Comp <> nil then
            NomeComp := Comp.Nome
          else
            NomeComp := '(sem comportamento)';
          IncrementarMapaContagem(MapaComp, NomeComp, Peso);
        end;

        Result[I].DistribuicaoFuncoes := ContarMapaParaTexto(MapaFunc);
        Result[I].DistribuicaoComportamentos := ContarMapaParaTexto(MapaComp);
      finally
        MapaFunc.Free;
        MapaComp.Free;
      end;
    end;
  finally
    Fases.Free;
  end;
end;

function TentarConverterData(const S: string; out Dt: TDateTime): Boolean;
var
  Limpo: string;
  Y, M, D: Word;
begin
  Result := False;
  Dt := 0;
  Limpo := Trim(S);
  if Length(Limpo) < 10 then Exit;

  // ISO: YYYY-MM-DD
  if (Limpo[5] = '-') and (Limpo[8] = '-') then
  begin
    Y := StrToIntDef(Copy(Limpo, 1, 4), 0);
    M := StrToIntDef(Copy(Limpo, 6, 2), 0);
    D := StrToIntDef(Copy(Limpo, 9, 2), 0);
    Result := TryEncodeDate(Y, M, D, Dt);
    Exit;
  end;

  // BR: DD/MM/YYYY
  if (Limpo[3] = '/') and (Limpo[6] = '/') then
  begin
    D := StrToIntDef(Copy(Limpo, 1, 2), 0);
    M := StrToIntDef(Copy(Limpo, 4, 2), 0);
    Y := StrToIntDef(Copy(Limpo, 7, 4), 0);
    Result := TryEncodeDate(Y, M, D, Dt);
    Exit;
  end;
end;

function LacunasDeRegistro(Caso: TCaso; DiasMinimos: Integer): TLacunaRegistroArray;
var
  Datas: array of TDateTime;
  I, J, N, Diff, Qtd: Integer;
  Dt, Tmp: TDateTime;
begin
  Result := nil;
  if (Caso = nil) or (Caso.Linhas.Count < 2) then Exit;

  Datas := nil;
  N := 0;
  for I := 0 to Caso.Linhas.Count - 1 do
  begin
    if TentarConverterData(Caso.Linhas[I].Data, Dt) then
    begin
      SetLength(Datas, N + 1);
      Datas[N] := Trunc(Dt);
      Inc(N);
    end;
  end;

  if N < 2 then Exit;

  // Ordena cronologicamente
  for I := 0 to N - 2 do
    for J := I + 1 to N - 1 do
      if Datas[J] < Datas[I] then
      begin
        Tmp := Datas[I];
        Datas[I] := Datas[J];
        Datas[J] := Tmp;
      end;

  Qtd := 0;
  for I := 0 to N - 2 do
  begin
    Diff := DaysBetween(Datas[I], Datas[I + 1]);
    if Diff >= DiasMinimos then
    begin
      SetLength(Result, Qtd + 1);
      Result[Qtd].DataInicio := FormatDateTime('yyyy-mm-dd', Datas[I]);
      Result[Qtd].DataFim := FormatDateTime('yyyy-mm-dd', Datas[I + 1]);
      Result[Qtd].DiasSemRegistro := Diff;
      Inc(Qtd);
    end;
  end;
end;

procedure PreencherResumoAnalises(Caso: TCaso; Saida: TStrings);
var
  Ants, Cads: TItemFrequenciaArray;
  Fases: TComparacaoFaseArray;
  Lacunas: TLacunaRegistroArray;
  I: Integer;
begin
  Saida.BeginUpdate;
  try
    Saida.Clear;
    if Caso = nil then
    begin
      Saida.Add('Nenhum caso selecionado.');
      Exit;
    end;

    Saida.Add(Format('Caso: %s (%d linhas registradas)',
      [IfThen(Trim(Caso.Codigo) <> '', Caso.Codigo, '(sem nome)'), Caso.Linhas.Count]));
    Saida.Add('');

    Saida.Add('=== 1. ANTECEDENTES FREQUENTES ===');
    Ants := AntecedentesFrequentes(Caso, 10);
    if Length(Ants) = 0 then
      Saida.Add('  (Nenhum antecedente registrado)')
    else
      for I := 0 to High(Ants) do
        Saida.Add(Format('  • %s — %dx (%.1f%%) [%s]',
          [Ants[I].Texto, Ants[I].Contagem, Ants[I].Percentual, Ants[I].Referencias]));

    Saida.Add('');
    Saida.Add('=== 2. CADEIAS REPETIDAS / LIGADAS ===');
    Cads := CadeiasRepetidas(Caso, 10);
    if Length(Cads) = 0 then
      Saida.Add('  (Nenhuma cadeia repetida ou ligação detectada)')
    else
      for I := 0 to High(Cads) do
        Saida.Add(Format('  • %s — %dx [%s]',
          [Cads[I].Texto, Cads[I].Contagem, Cads[I].Referencias]));

    Saida.Add('');
    Saida.Add('=== 3. COMPARAÇÃO ENTRE FASES ===');
    Fases := ComparacaoEntreFases(Caso);
    if Length(Fases) = 0 then
      Saida.Add('  (Nenhuma fase registrada)')
    else
      for I := 0 to High(Fases) do
      begin
        Saida.Add(Format('  ▸ %s: %d linha(s), contagem total = %d',
          [Fases[I].Fase, Fases[I].TotalLinhas, Fases[I].TotalContagem]));
        Saida.Add('      Funções: ' + Fases[I].DistribuicaoFuncoes);
        Saida.Add('      Comportamentos: ' + Fases[I].DistribuicaoComportamentos);
      end;

    Saida.Add('');
    Saida.Add('=== 4. LACUNAS DE REGISTRO (≥ 7 DIAS) ===');
    Lacunas := LacunasDeRegistro(Caso, 7);
    if Length(Lacunas) = 0 then
      Saida.Add('  (Nenhuma lacuna ≥ 7 dias encontrada)')
    else
      for I := 0 to High(Lacunas) do
        Saida.Add(Format('  • %s até %s (%d dias sem registro)',
          [Lacunas[I].DataInicio, Lacunas[I].DataFim, Lacunas[I].DiasSemRegistro]));
  finally
    Saida.EndUpdate;
  end;
end;

end.
