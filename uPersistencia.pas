unit uPersistencia;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils, fpjson, uModelo;

type
  EPersistenciaException = class(Exception);

function ArquivoEstaCriptografado(const Caminho: string): Boolean;
function DocumentoParaJSONString(Doc: TDocumentoAC): UTF8String;
function JSONStringParaDocumento(const TextoJSON: UTF8String): TDocumentoAC;
procedure SalvarDocumento(Doc: TDocumentoAC; const Caminho: string; const SenhaUTF8: UTF8String = '');
function CarregarDocumento(const Caminho: string; const SenhaUTF8: UTF8String = ''): TDocumentoAC;
function MesclarCasos(Destino, Origem: TDocumentoAC; SubstituirExistentes: Boolean): Integer;

function CasoParaJSON(Caso: TCaso): TJSONObject;
function JSONParaCaso(JObj: TJSONObject): TCaso;
function CasoParaJSONCompacto(Caso: TCaso): string;
procedure SubstituirConteudoCasoPorJSON(CasoDestino: TCaso; const TextoJSON: string);

function ElementoQuadroLivreParaJSON(El: TElementoQuadroLivre): TJSONObject;
function JSONParaElementoQuadroLivre(JObj: TJSONObject): TElementoQuadroLivre;
function QuadroBrancoParaJSONString(CasoQuadro: TCaso; const Titulo: string = ''): UTF8String;
procedure JSONStringParaQuadroBranco(const TextoJSON: UTF8String; CasoDestino: TCaso; out Titulo: string);
procedure SalvarQuadroBranco(CasoQuadro: TCaso; const Caminho: string; const Titulo: string = '');
procedure CarregarQuadroBranco(const Caminho: string; CasoDestino: TCaso; out Titulo: string);

function CaminhoPreferenciasLocais(ParaEscrita: Boolean = False): string;
function CarregarPreferenciasLocais(CfgDestino: TConfiguracoes): Boolean;
procedure SalvarPreferenciasLocais(CfgOrigem: TConfiguracoes);

implementation

uses
  jsonparser, Math, uCripto;

function ChaveNaLista(const Chave: string; const Conhecidas: array of string): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := Low(Conhecidas) to High(Conhecidas) do
    if Chave = Conhecidas[I] then
      Exit(True);
end;

procedure CapturarCamposExtras(Origem, DestinoExtras: TJSONObject; const Conhecidas: array of string);
var
  I: Integer;
  NomeChave: string;
begin
  DestinoExtras.Clear;
  if Origem = nil then Exit;
  for I := 0 to Origem.Count - 1 do
  begin
    NomeChave := Origem.Names[I];
    if not ChaveNaLista(NomeChave, Conhecidas) then
      DestinoExtras.Add(NomeChave, Origem.Items[I].Clone);
  end;
end;

procedure AplicarCamposExtras(OrigemExtras, Destino: TJSONObject);
var
  I: Integer;
  NomeChave: string;
begin
  if (OrigemExtras = nil) or (Destino = nil) then Exit;
  for I := 0 to OrigemExtras.Count - 1 do
  begin
    NomeChave := OrigemExtras.Names[I];
    if Destino.IndexOfName(NomeChave) < 0 then
      Destino.Add(NomeChave, OrigemExtras.Items[I].Clone);
  end;
end;

procedure DefinirOuSubstituir(Obj: TJSONObject; const Nome: string; Valor: TJSONData);
var
  Idx: Integer;
begin
  Idx := Obj.IndexOfName(Nome);
  if Idx >= 0 then
    Obj.Delete(Idx);
  Obj.Add(Nome, Valor);
end;

procedure DefinirStrOpcional(Obj: TJSONObject; const Nome, Valor: string);
var
  Idx: Integer;
begin
  if Trim(Valor) <> '' then
    DefinirOuSubstituir(Obj, Nome, TJSONString.Create(Valor))
  else
  begin
    Idx := Obj.IndexOfName(Nome);
    if Idx >= 0 then
      Obj.Delete(Idx);
  end;
end;

procedure RemoverChaveSeExistir(Obj: TJSONObject; const Nome: string);
var
  Idx: Integer;
begin
  Idx := Obj.IndexOfName(Nome);
  if Idx >= 0 then
    Obj.Delete(Idx);
end;

function LerStr(Obj: TJSONObject; const Nome: string; const Padrao: string = ''): string;
var
  D: TJSONData;
begin
  D := Obj.Find(Nome);
  if (D <> nil) and (D.JSONType <> jtNull) then
    Result := D.AsString
  else
    Result := Padrao;
end;

function LerInt(Obj: TJSONObject; const Nome: string; Padrao: Integer = 0): Integer;
var
  D: TJSONData;
begin
  D := Obj.Find(Nome);
  if (D <> nil) and (D.JSONType in [jtNumber]) then
    Result := D.AsInteger
  else
    Result := Padrao;
end;

function LerFloat(Obj: TJSONObject; const Nome: string; Padrao: Double = 0.0): Double;
var
  D: TJSONData;
begin
  D := Obj.Find(Nome);
  if (D <> nil) and (D.JSONType in [jtNumber]) then
    Result := D.AsFloat
  else
    Result := Padrao;
end;

function LerBool(Obj: TJSONObject; const Nome: string; Padrao: Boolean = False): Boolean;
var
  D: TJSONData;
begin
  D := Obj.Find(Nome);
  if (D <> nil) and (D.JSONType = jtBoolean) then
    Result := D.AsBoolean
  else
    Result := Padrao;
end;

function PosicaoParaJSON(Pos: TPosicaoNo): TJSONObject;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(Pos.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'linha_id', TJSONString.Create(Pos.LinhaId));
  DefinirOuSubstituir(Result, 'x', TJSONFloatNumber.Create(Pos.X));
  DefinirOuSubstituir(Result, 'y', TJSONFloatNumber.Create(Pos.Y));
  DefinirOuSubstituir(Result, 'largura', TJSONFloatNumber.Create(Pos.Largura));
  DefinirOuSubstituir(Result, 'altura', TJSONFloatNumber.Create(Pos.Altura));
end;

function JSONParaPosicao(JObj: TJSONObject): TPosicaoNo;
var
  BaseId, Parte: string;
begin
  Result := TPosicaoNo.Create;
  Result.LinhaId := LerStr(JObj, 'linha_id', '');
  SepararChavePosicao(Result.LinhaId, BaseId, Parte);
  Result.X := LerFloat(JObj, 'x', 60.0);
  Result.Y := LerFloat(JObj, 'y', 60.0);
  if Parte <> '' then
  begin
    Result.Largura := LerFloat(JObj, 'largura', LARGURA_BLOCO_SOLTO);
    Result.Altura := LerFloat(JObj, 'altura', ALTURA_BLOCO_SOLTO);
    if Result.Largura < 100 then Result.Largura := LARGURA_BLOCO_SOLTO;
    if Result.Altura < 60 then Result.Altura := ALTURA_BLOCO_SOLTO;
  end
  else
  begin
    Result.Largura := LerFloat(JObj, 'largura', LARGURA_NO_PADRAO);
    Result.Altura := LerFloat(JObj, 'altura', ALTURA_NO_PADRAO);
    if Result.Largura < 140 then Result.Largura := LARGURA_NO_PADRAO;
    if Result.Altura < 90 then Result.Altura := ALTURA_NO_PADRAO;
  end;
  CapturarCamposExtras(JObj, Result.CamposExtras, ['linha_id', 'x', 'y', 'largura', 'altura']);
end;

function ComportamentoParaJSON(Comp: TComportamento): TJSONObject;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(Comp.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'id', TJSONString.Create(Comp.Id));
  DefinirOuSubstituir(Result, 'nome', TJSONString.Create(Comp.Nome));
  DefinirOuSubstituir(Result, 'definicao_operacional', TJSONString.Create(Comp.DefinicaoOperacional));
  DefinirOuSubstituir(Result, 'cor_hex', TJSONString.Create(Comp.CorHex));
  DefinirOuSubstituir(Result, 'status', TJSONString.Create(Comp.Status));
end;

function JSONParaComportamento(JObj: TJSONObject): TComportamento;
begin
  Result := TComportamento.Create;
  Result.Id := LerStr(JObj, 'id', GerarId('b-'));
  Result.Nome := LerStr(JObj, 'nome', '');
  Result.DefinicaoOperacional := LerStr(JObj, 'definicao_operacional', '');
  Result.CorHex := LerStr(JObj, 'cor_hex', '#1D6FD8');
  Result.Status := LerStr(JObj, 'status', 'ativo');
  CapturarCamposExtras(JObj, Result.CamposExtras,
    ['id', 'nome', 'definicao_operacional', 'cor_hex', 'status']);
end;

function LinhaParaJSON(L: TLinha): TJSONObject;
var
  JArrLiga, JArrHist, JArrLigacoes, JArrPts: TJSONArray;
  JLig, JPt: TJSONObject;
  LV: TLigacaoVisual;
  I, K: Integer;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(L.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'id', TJSONString.Create(L.Id));
  DefinirOuSubstituir(Result, 'numero_curto', TJSONIntegerNumber.Create(L.NumeroCurto));
  DefinirOuSubstituir(Result, 'comportamento_id', TJSONString.Create(L.ComportamentoId));
  DefinirOuSubstituir(Result, 'data', TJSONString.Create(L.Data));
  DefinirOuSubstituir(Result, 'fase', TJSONString.Create(L.Fase));
  DefinirOuSubstituir(Result, 'antecedente', TJSONString.Create(L.Antecedente));
  DefinirOuSubstituir(Result, 'resposta', TJSONString.Create(L.Resposta));
  DefinirOuSubstituir(Result, 'consequencia', TJSONString.Create(L.Consequencia));
  DefinirOuSubstituir(Result, 'funcao', TJSONString.Create(L.Funcao));
  DefinirOuSubstituir(Result, 'operacao_motivadora', TJSONString.Create(L.OperacaoMotivadora));
  DefinirOuSubstituir(Result, 'contagem', TJSONIntegerNumber.Create(L.Contagem));
  DefinirOuSubstituir(Result, 'observacoes', TJSONString.Create(L.Observacoes));

  JArrLiga := TJSONArray.Create;
  for I := 0 to L.LigaSeA.Count - 1 do
    JArrLiga.Add(L.LigaSeA[I]);
  DefinirOuSubstituir(Result, 'liga_se_a', JArrLiga);

  // Grava campo opcional "ligacoes" apenas se houver customizações de trajeto/estilo
  JArrLigacoes := nil;
  for I := 0 to L.LigacoesVisuais.Count - 1 do
  begin
    LV := L.LigacoesVisuais[I];
    if (not L.TemLigacaoPara(LV.DestinoId)) or LV.EhPadrao then Continue;
    if JArrLigacoes = nil then
      JArrLigacoes := TJSONArray.Create;

    JLig := TJSONObject.Create;
    AplicarCamposExtras(LV.CamposExtras, JLig);
    DefinirOuSubstituir(JLig, 'destino_id', TJSONString.Create(LV.DestinoId));
    if Trim(LV.Modo) <> '' then
      DefinirOuSubstituir(JLig, 'modo', TJSONString.Create(LV.Modo));
    if Trim(LV.Rotulo) <> '' then
      DefinirOuSubstituir(JLig, 'rotulo', TJSONString.Create(LV.Rotulo));
    if Trim(LV.CorHex) <> '' then
      DefinirOuSubstituir(JLig, 'cor_hex', TJSONString.Create(LV.CorHex));
    if LV.Espessura > 0 then
      DefinirOuSubstituir(JLig, 'espessura', TJSONIntegerNumber.Create(LV.Espessura));
    if Trim(LV.ZOrdem) <> '' then
      DefinirOuSubstituir(JLig, 'z_ordem', TJSONString.Create(LV.ZOrdem));

    if Length(LV.Pontos) > 0 then
    begin
      JArrPts := TJSONArray.Create;
      for K := 0 to High(LV.Pontos) do
      begin
        JPt := TJSONObject.Create;
        JPt.Add('x', LV.Pontos[K].X);
        JPt.Add('y', LV.Pontos[K].Y);
        JArrPts.Add(JPt);
      end;
      DefinirOuSubstituir(JLig, 'pontos', JArrPts);
    end;
    JArrLigacoes.Add(JLig);
  end;
  if JArrLigacoes <> nil then
    DefinirOuSubstituir(Result, 'ligacoes', JArrLigacoes)
  else if Result.IndexOfName('ligacoes') >= 0 then
    Result.Delete(Result.IndexOfName('ligacoes'));

  JArrHist := TJSONArray.Create;
  for I := 0 to L.Historico.Count - 1 do
    JArrHist.Add(L.Historico[I]);
  DefinirOuSubstituir(Result, 'historico', JArrHist);
end;

function JSONParaLinha(JObj: TJSONObject): TLinha;
var
  JArrSub, JArrPts: TJSONArray;
  D, DPts: TJSONData;
  JLig, JPt: TJSONObject;
  LV: TLigacaoVisual;
  DestId: string;
  I, K: Integer;
begin
  Result := TLinha.Create;
  Result.Id := LerStr(JObj, 'id', GerarId('l-'));
  Result.NumeroCurto := LerInt(JObj, 'numero_curto', 1);
  Result.ComportamentoId := LerStr(JObj, 'comportamento_id', '');
  Result.Data := LerStr(JObj, 'data', '');
  Result.Fase := LerStr(JObj, 'fase', '');
  Result.Antecedente := LerStr(JObj, 'antecedente', '');
  Result.Resposta := LerStr(JObj, 'resposta', '');
  Result.Consequencia := LerStr(JObj, 'consequencia', '');
  Result.Funcao := LerStr(JObj, 'funcao', '');
  Result.OperacaoMotivadora := LerStr(JObj, 'operacao_motivadora', '');
  Result.Contagem := LerInt(JObj, 'contagem', 1);
  if Result.Contagem < 1 then Result.Contagem := 1;
  Result.Observacoes := LerStr(JObj, 'observacoes', '');

  D := JObj.Find('liga_se_a');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrSub := TJSONArray(D);
    for I := 0 to JArrSub.Count - 1 do
      if JArrSub.Items[I].JSONType = jtString then
        Result.AdicionarLigacao(JArrSub.Items[I].AsString);
  end;

  // Campo opcional "ligacoes" com pontos de dobra, rótulo, estilo e z-ordem
  D := JObj.Find('ligacoes');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrSub := TJSONArray(D);
    for I := 0 to JArrSub.Count - 1 do
    begin
      if JArrSub.Items[I].JSONType <> jtObject then Continue;
      JLig := TJSONObject(JArrSub.Items[I]);
      DestId := LerStr(JLig, 'destino_id', '');
      if (DestId = '') or (DestId = Result.Id) then Continue;
      Result.AdicionarLigacao(DestId);
      LV := Result.ObterOuCriarLigacaoVisual(DestId);
      LV.Modo := LerStr(JLig, 'modo', '');
      LV.Rotulo := LerStr(JLig, 'rotulo', '');
      LV.CorHex := LerStr(JLig, 'cor_hex', '');
      LV.Espessura := LerInt(JLig, 'espessura', 0);
      LV.ZOrdem := LerStr(JLig, 'z_ordem', '');

      DPts := JLig.Find('pontos');
      if (DPts <> nil) and (DPts.JSONType = jtArray) then
      begin
        JArrPts := TJSONArray(DPts);
        SetLength(LV.Pontos, JArrPts.Count);
        for K := 0 to JArrPts.Count - 1 do
          if JArrPts.Items[K].JSONType = jtObject then
          begin
            JPt := TJSONObject(JArrPts.Items[K]);
            LV.Pontos[K].X := LerFloat(JPt, 'x', 0.0);
            LV.Pontos[K].Y := LerFloat(JPt, 'y', 0.0);
          end;
      end;

      CapturarCamposExtras(JLig, LV.CamposExtras, [
        'destino_id', 'modo', 'rotulo', 'cor_hex', 'espessura', 'z_ordem', 'pontos'
      ]);
      Result.LimparLigacaoVisualSePadrao(DestId);
    end;
  end;

  D := JObj.Find('historico');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrSub := TJSONArray(D);
    for I := 0 to JArrSub.Count - 1 do
      if JArrSub.Items[I].JSONType = jtString then
        Result.Historico.Add(JArrSub.Items[I].AsString);
  end;

  CapturarCamposExtras(JObj, Result.CamposExtras, [
    'id', 'numero_curto', 'comportamento_id', 'data', 'fase',
    'antecedente', 'resposta', 'consequencia', 'funcao',
    'operacao_motivadora', 'contagem', 'liga_se_a', 'ligacoes', 'observacoes', 'historico'
  ]);
end;

function NotaParaJSON(Nota: TNotaCaderno): TJSONObject;
var
  JArrRefs: TJSONArray;
  I: Integer;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(Nota.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'id', TJSONString.Create(Nota.Id));
  DefinirOuSubstituir(Result, 'tipo', TJSONString.Create(Nota.Tipo));
  DefinirOuSubstituir(Result, 'status', TJSONString.Create(Nota.Status));
  DefinirOuSubstituir(Result, 'texto', TJSONString.Create(Nota.Texto));
  DefinirOuSubstituir(Result, 'data_hora', TJSONString.Create(Nota.DataHora));

  JArrRefs := TJSONArray.Create;
  for I := 0 to Nota.Referencias.Count - 1 do
    JArrRefs.Add(Nota.Referencias[I]);
  DefinirOuSubstituir(Result, 'referencias', JArrRefs);
end;

function JSONParaNota(JObj: TJSONObject): TNotaCaderno;
var
  JArrSub: TJSONArray;
  D: TJSONData;
  I: Integer;
begin
  Result := TNotaCaderno.Create;
  Result.Id := LerStr(JObj, 'id', GerarId('n-'));
  Result.Tipo := LerStr(JObj, 'tipo', 'hipotese_funcional');
  Result.Status := LerStr(JObj, 'status', 'aberta');
  Result.Texto := LerStr(JObj, 'texto', '');
  Result.DataHora := LerStr(JObj, 'data_hora', DataHoraISOAtual);

  D := JObj.Find('referencias');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrSub := TJSONArray(D);
    for I := 0 to JArrSub.Count - 1 do
      if JArrSub.Items[I].JSONType = jtString then
        Result.Referencias.Add(JArrSub.Items[I].AsString);
  end
  else
    Result.AtualizarReferenciasDoTexto;

  CapturarCamposExtras(JObj, Result.CamposExtras,
    ['id', 'tipo', 'status', 'texto', 'referencias', 'data_hora']);
end;

function QueixaOBMParaJSON(Q: TQueixaOBM): TJSONObject;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(Q.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'id', TJSONString.Create(Q.Id));
  DefinirOuSubstituir(Result, 'queixa', TJSONString.Create(Q.Queixa));
  DefinirOuSubstituir(Result, 'evidencia', TJSONString.Create(Q.Evidencia));
  DefinirOuSubstituir(Result, 'observavel_medida', TJSONString.Create(Q.ObservavelMedida));
end;

function JSONParaQueixaOBM(JObj: TJSONObject): TQueixaOBM;
begin
  Result := TQueixaOBM.Create;
  Result.Id := LerStr(JObj, 'id', GerarId('q-'));
  Result.Queixa := LerStr(JObj, 'queixa', '');
  Result.Evidencia := LerStr(JObj, 'evidencia', '');
  Result.ObservavelMedida := LerStr(JObj, 'observavel_medida', '');
  CapturarCamposExtras(JObj, Result.CamposExtras,
    ['id', 'queixa', 'evidencia', 'observavel_medida']);
end;

function EtapaTimelineOBMParaJSON(Etapa: TEtapaTimelineOBM): TJSONObject;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(Etapa.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'id', TJSONString.Create(Etapa.Id));
  DefinirOuSubstituir(Result, 'fase', TJSONString.Create(Etapa.Fase));
  DefinirOuSubstituir(Result, 'periodo', TJSONString.Create(Etapa.Periodo));
  DefinirOuSubstituir(Result, 'o_que_acontece', TJSONString.Create(Etapa.OQueAcontece));
  DefinirOuSubstituir(Result, 'dados_coletados', TJSONString.Create(Etapa.DadosColetados));
  DefinirOuSubstituir(Result, 'responsavel', TJSONString.Create(Etapa.Responsavel));
end;

function JSONParaEtapaTimelineOBM(JObj: TJSONObject): TEtapaTimelineOBM;
begin
  Result := TEtapaTimelineOBM.Create;
  Result.Id := LerStr(JObj, 'id', GerarId('t-'));
  Result.Fase := LerStr(JObj, 'fase', '');
  Result.Periodo := LerStr(JObj, 'periodo', '');
  Result.OQueAcontece := LerStr(JObj, 'o_que_acontece', '');
  Result.DadosColetados := LerStr(JObj, 'dados_coletados', '');
  Result.Responsavel := LerStr(JObj, 'responsavel', '');
  CapturarCamposExtras(JObj, Result.CamposExtras,
    ['id', 'fase', 'periodo', 'o_que_acontece', 'dados_coletados', 'responsavel']);
end;

function PinpointParaJSON(P: TPinpoint): TJSONObject;
var
  JArrTimeline: TJSONArray;
  I: Integer;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(P.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'id', TJSONString.Create(P.Id));
  DefinirOuSubstituir(Result, 'descricao', TJSONString.Create(P.Descricao));
  DefinirOuSubstituir(Result, 'pessoa_funcao', TJSONString.Create(P.PessoaFuncao));
  DefinirOuSubstituir(Result, 'medida_possivel', TJSONString.Create(P.MedidaPossivel));
  DefinirOuSubstituir(Result, 'importancia_sistema', TJSONString.Create(P.ImportanciaSistema));
  DefinirOuSubstituir(Result, 'prioritario', TJSONBoolean.Create(P.Prioritario));

  DefinirStrOpcional(Result, 'justificativa_prioridade', P.JustificativaPrioridade);
  DefinirStrOpcional(Result, 'definicao_operacional', P.DefinicaoOperacional);
  DefinirStrOpcional(Result, 'unidade_medida', P.UnidadeMedida);
  DefinirStrOpcional(Result, 'fonte_dados', P.FonteDados);
  DefinirStrOpcional(Result, 'frequencia_coleta', P.FrequenciaColeta);
  DefinirStrOpcional(Result, 'linha_base', P.LinhaBase);
  DefinirStrOpcional(Result, 'indicadores_contexto', P.IndicadoresContexto);
  DefinirStrOpcional(Result, 'criterio_melhora', P.CriterioMelhora);
  DefinirStrOpcional(Result, 'manutencao_melhora', P.ManutencaoMelhora);
  DefinirStrOpcional(Result, 'indicador_efeito_colateral', P.IndicadorEfeitoColateral);
  DefinirStrOpcional(Result, 'resultados_esperados', P.ResultadosEsperados);

  if P.Timeline.Count > 0 then
  begin
    JArrTimeline := TJSONArray.Create;
    for I := 0 to P.Timeline.Count - 1 do
      JArrTimeline.Add(EtapaTimelineOBMParaJSON(P.Timeline[I]));
    DefinirOuSubstituir(Result, 'timeline', JArrTimeline);
  end
  else
    RemoverChaveSeExistir(Result, 'timeline');
end;

function JSONParaPinpoint(JObj: TJSONObject): TPinpoint;
var
  JArrTimeline: TJSONArray;
  D: TJSONData;
  I: Integer;
begin
  Result := TPinpoint.Create;
  Result.Id := LerStr(JObj, 'id', GerarId('p-'));
  Result.Descricao := LerStr(JObj, 'descricao', '');
  Result.PessoaFuncao := LerStr(JObj, 'pessoa_funcao', '');
  Result.MedidaPossivel := LerStr(JObj, 'medida_possivel', '');
  Result.ImportanciaSistema := LerStr(JObj, 'importancia_sistema', '');
  Result.Prioritario := LerBool(JObj, 'prioritario', False);
  Result.JustificativaPrioridade := LerStr(JObj, 'justificativa_prioridade', '');
  Result.DefinicaoOperacional := LerStr(JObj, 'definicao_operacional', '');
  Result.UnidadeMedida := LerStr(JObj, 'unidade_medida', '');
  Result.FonteDados := LerStr(JObj, 'fonte_dados', '');
  Result.FrequenciaColeta := LerStr(JObj, 'frequencia_coleta', '');
  Result.LinhaBase := LerStr(JObj, 'linha_base', '');
  Result.IndicadoresContexto := LerStr(JObj, 'indicadores_contexto', '');
  Result.CriterioMelhora := LerStr(JObj, 'criterio_melhora', '');
  Result.ManutencaoMelhora := LerStr(JObj, 'manutencao_melhora', '');
  Result.IndicadorEfeitoColateral := LerStr(JObj, 'indicador_efeito_colateral', '');
  Result.ResultadosEsperados := LerStr(JObj, 'resultados_esperados', '');

  D := JObj.Find('timeline');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrTimeline := TJSONArray(D);
    for I := 0 to JArrTimeline.Count - 1 do
      if JArrTimeline.Items[I].JSONType = jtObject then
        Result.Timeline.Add(JSONParaEtapaTimelineOBM(TJSONObject(JArrTimeline.Items[I])));
  end;

  CapturarCamposExtras(JObj, Result.CamposExtras, [
    'id', 'descricao', 'pessoa_funcao', 'medida_possivel', 'importancia_sistema',
    'prioritario', 'justificativa_prioridade', 'definicao_operacional',
    'unidade_medida', 'fonte_dados', 'frequencia_coleta', 'linha_base',
    'indicadores_contexto', 'criterio_melhora', 'manutencao_melhora',
    'indicador_efeito_colateral', 'resultados_esperados', 'timeline'
  ]);
end;

function IntervencaoOBMParaJSON(Interv: TIntervencaoOBM): TJSONObject;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(Interv.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'id', TJSONString.Create(Interv.Id));
  DefinirStrOpcional(Result, 'pinpoint_id', Interv.PinpointId);
  DefinirOuSubstituir(Result, 'componente', TJSONString.Create(Interv.Componente));
  DefinirOuSubstituir(Result, 'responsavel', TJSONString.Create(Interv.Responsavel));
  DefinirOuSubstituir(Result, 'mudanca_contingencia', TJSONString.Create(Interv.MudancaContingencia));
  DefinirOuSubstituir(Result, 'verificacao_integridade', TJSONString.Create(Interv.VerificacaoIntegridade));
end;

function JSONParaIntervencaoOBM(JObj: TJSONObject): TIntervencaoOBM;
begin
  Result := TIntervencaoOBM.Create;
  Result.Id := LerStr(JObj, 'id', GerarId('i-'));
  Result.PinpointId := LerStr(JObj, 'pinpoint_id', '');
  Result.Componente := LerStr(JObj, 'componente', '');
  Result.Responsavel := LerStr(JObj, 'responsavel', '');
  Result.MudancaContingencia := LerStr(JObj, 'mudanca_contingencia', '');
  Result.VerificacaoIntegridade := LerStr(JObj, 'verificacao_integridade', '');
  CapturarCamposExtras(JObj, Result.CamposExtras, [
    'id', 'pinpoint_id', 'componente', 'responsavel',
    'mudanca_contingencia', 'verificacao_integridade'
  ]);
end;

function NoOrganogramaParaJSON(No: TNoOrganograma): TJSONObject;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(No.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'id', TJSONString.Create(No.Id));
  DefinirOuSubstituir(Result, 'titulo', TJSONString.Create(No.Titulo));
  DefinirOuSubstituir(Result, 'descricao', TJSONString.Create(No.Descricao));
  DefinirOuSubstituir(Result, 'tipo_no', TJSONString.Create(TipoNoOrganogramaParaStr(No.TipoNo)));
  DefinirOuSubstituir(Result, 'x', TJSONFloatNumber.Create(No.X));
  DefinirOuSubstituir(Result, 'y', TJSONFloatNumber.Create(No.Y));
  DefinirOuSubstituir(Result, 'largura', TJSONFloatNumber.Create(No.Largura));
  DefinirOuSubstituir(Result, 'altura', TJSONFloatNumber.Create(No.Altura));
  DefinirStrOpcional(Result, 'cor_hex', No.CorHex);
  DefinirStrOpcional(Result, 'selo', SeloOrganogramaParaStr(No.Selo));
end;

function JSONParaNoOrganograma(JObj: TJSONObject): TNoOrganograma;
begin
  Result := TNoOrganograma.Create;
  Result.Id := LerStr(JObj, 'id', GerarId('on-'));
  Result.Titulo := LerStr(JObj, 'titulo', '');
  Result.Descricao := LerStr(JObj, 'descricao', '');
  Result.TipoNo := StrParaTipoNoOrganograma(LerStr(JObj, 'tipo_no', 'setor'));
  Result.X := LerFloat(JObj, 'x', 60.0);
  Result.Y := LerFloat(JObj, 'y', 60.0);
  Result.Largura := LerFloat(JObj, 'largura', LARGURA_NO_ORGANOGRAMA);
  Result.Altura := LerFloat(JObj, 'altura', ALTURA_NO_ORGANOGRAMA);
  if Result.Largura < 100 then Result.Largura := LARGURA_NO_ORGANOGRAMA;
  if Result.Altura < 56 then Result.Altura := ALTURA_NO_ORGANOGRAMA;
  Result.CorHex := LerStr(JObj, 'cor_hex', '');
  Result.Selo := StrParaSeloOrganograma(LerStr(JObj, 'selo', ''));
  CapturarCamposExtras(JObj, Result.CamposExtras, [
    'id', 'titulo', 'descricao', 'tipo_no', 'x', 'y', 'largura', 'altura', 'cor_hex', 'selo'
  ]);
end;

function ArestaOrganogramaParaJSON(Aresta: TArestaOrganograma): TJSONObject;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(Aresta.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'id', TJSONString.Create(Aresta.Id));
  DefinirOuSubstituir(Result, 'origem_id', TJSONString.Create(Aresta.OrigemId));
  DefinirOuSubstituir(Result, 'destino_id', TJSONString.Create(Aresta.DestinoId));
  DefinirOuSubstituir(Result, 'tipo_seta', TJSONString.Create(TipoSetaOrganogramaParaStr(Aresta.TipoSeta)));
  DefinirStrOpcional(Result, 'rotulo', Aresta.Rotulo);
end;

function JSONParaArestaOrganograma(JObj: TJSONObject): TArestaOrganograma;
begin
  Result := TArestaOrganograma.Create;
  Result.Id := LerStr(JObj, 'id', GerarId('oa-'));
  Result.OrigemId := LerStr(JObj, 'origem_id', '');
  Result.DestinoId := LerStr(JObj, 'destino_id', '');
  Result.TipoSeta := StrParaTipoSetaOrganograma(LerStr(JObj, 'tipo_seta', 'trabalho'));
  Result.Rotulo := LerStr(JObj, 'rotulo', '');
  CapturarCamposExtras(JObj, Result.CamposExtras, [
    'id', 'origem_id', 'destino_id', 'tipo_seta', 'rotulo'
  ]);
end;

function OrganogramaParaJSON(Org: TOrganogramaFuncional): TJSONObject;
var
  JArrNos, JArrArestas: TJSONArray;
  I: Integer;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(Org.CamposExtras, Result);

  JArrNos := TJSONArray.Create;
  for I := 0 to Org.Nos.Count - 1 do
    JArrNos.Add(NoOrganogramaParaJSON(Org.Nos[I]));
  DefinirOuSubstituir(Result, 'nos', JArrNos);

  JArrArestas := TJSONArray.Create;
  for I := 0 to Org.Arestas.Count - 1 do
    JArrArestas.Add(ArestaOrganogramaParaJSON(Org.Arestas[I]));
  DefinirOuSubstituir(Result, 'arestas', JArrArestas);
end;

procedure JSONParaOrganograma(JObj: TJSONObject; Org: TOrganogramaFuncional);
var
  JArrSub: TJSONArray;
  D: TJSONData;
  I: Integer;
begin
  if (JObj = nil) or (Org = nil) then Exit;
  Org.Limpar;

  D := JObj.Find('nos');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrSub := TJSONArray(D);
    for I := 0 to JArrSub.Count - 1 do
      if JArrSub.Items[I].JSONType = jtObject then
        Org.Nos.Add(JSONParaNoOrganograma(TJSONObject(JArrSub.Items[I])));
  end;

  D := JObj.Find('arestas');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrSub := TJSONArray(D);
    for I := 0 to JArrSub.Count - 1 do
      if JArrSub.Items[I].JSONType = jtObject then
        Org.Arestas.Add(JSONParaArestaOrganograma(TJSONObject(JArrSub.Items[I])));
  end;

  CapturarCamposExtras(JObj, Org.CamposExtras, ['nos', 'arestas']);
end;

procedure NormalizarCropElementoQL(var CEsq, CTopo, CDir, CBase: Double);
var
  SomaH, SomaV, Esc: Double;
begin
  CEsq := EnsureRange(CEsq, 0.0, 0.94);
  CTopo := EnsureRange(CTopo, 0.0, 0.94);
  CDir := EnsureRange(CDir, 0.0, 0.94);
  CBase := EnsureRange(CBase, 0.0, 0.94);
  SomaH := CEsq + CDir;
  if SomaH >= 0.95 then
  begin
    Esc := 0.949 / SomaH;
    CEsq := CEsq * Esc;
    CDir := CDir * Esc;
  end;
  SomaV := CTopo + CBase;
  if SomaV >= 0.95 then
  begin
    Esc := 0.949 / SomaV;
    CTopo := CTopo * Esc;
    CBase := CBase * Esc;
  end;
end;

function ElementoQuadroLivreParaJSON(El: TElementoQuadroLivre): TJSONObject;
var
  JArrPts: TJSONArray;
  JPt: TJSONObject;
  I, RaioC, Bril, Contr: Integer;
  CEsq, CTopo, CDir, CBase: Double;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(El.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'id', TJSONString.Create(El.Id));
  DefinirOuSubstituir(Result, 'tipo', TJSONString.Create(TipoElementoQuadroLivreParaStr(El.Tipo)));
  DefinirOuSubstituir(Result, 'x', TJSONFloatNumber.Create(El.X));
  DefinirOuSubstituir(Result, 'y', TJSONFloatNumber.Create(El.Y));
  DefinirOuSubstituir(Result, 'largura', TJSONFloatNumber.Create(El.Largura));
  DefinirOuSubstituir(Result, 'altura', TJSONFloatNumber.Create(El.Altura));
  DefinirStrOpcional(Result, 'cor_borda_hex', El.CorBordaHex);
  DefinirStrOpcional(Result, 'cor_fundo_hex', El.CorFundoHex);
  DefinirOuSubstituir(Result, 'espessura', TJSONIntegerNumber.Create(EnsureRange(El.Espessura, 1, 8)));
  DefinirStrOpcional(Result, 'texto', El.Texto);
  if El.ZOrdem <> 0 then
    DefinirOuSubstituir(Result, 'z_ordem', TJSONIntegerNumber.Create(El.ZOrdem))
  else
    RemoverChaveSeExistir(Result, 'z_ordem');

  DefinirStrOpcional(Result, 'origem_id', El.OrigemId);
  DefinirStrOpcional(Result, 'ancora_origem', AncoraQuadroLivreParaStr(El.AncoraOrigem));
  DefinirStrOpcional(Result, 'destino_id', El.DestinoId);
  DefinirStrOpcional(Result, 'ancora_destino', AncoraQuadroLivreParaStr(El.AncoraDestino));
  if El.EstiloConector <> ecqReto then
    DefinirOuSubstituir(Result, 'estilo_conector', TJSONString.Create(EstiloConectorQLParaStr(El.EstiloConector)))
  else
    RemoverChaveSeExistir(Result, 'estilo_conector');

  DefinirStrOpcional(Result, 'imagem_base64', El.ImagemBase64);
  DefinirStrOpcional(Result, 'imagem_mime', El.ImagemMime);
  if EnsureRange(El.Opacidade, 0, 100) <> 100 then
    DefinirOuSubstituir(Result, 'opacidade', TJSONIntegerNumber.Create(EnsureRange(El.Opacidade, 0, 100)))
  else
    RemoverChaveSeExistir(Result, 'opacidade');
  if (El.RotacaoGraus mod 360) <> 0 then
    DefinirOuSubstituir(Result, 'rotacao_graus', TJSONIntegerNumber.Create(((El.RotacaoGraus mod 360) + 360) mod 360))
  else
    RemoverChaveSeExistir(Result, 'rotacao_graus');
  if El.EspelharH then
    DefinirOuSubstituir(Result, 'espelhar_h', TJSONBoolean.Create(True))
  else
    RemoverChaveSeExistir(Result, 'espelhar_h');
  if El.EspelharV then
    DefinirOuSubstituir(Result, 'espelhar_v', TJSONBoolean.Create(True))
  else
    RemoverChaveSeExistir(Result, 'espelhar_v');
  CEsq := El.CropEsq;
  CTopo := El.CropTopo;
  CDir := El.CropDir;
  CBase := El.CropBase;
  NormalizarCropElementoQL(CEsq, CTopo, CDir, CBase);
  if CEsq > 0.0001 then
    DefinirOuSubstituir(Result, 'crop_esq', TJSONFloatNumber.Create(CEsq))
  else
    RemoverChaveSeExistir(Result, 'crop_esq');
  if CTopo > 0.0001 then
    DefinirOuSubstituir(Result, 'crop_topo', TJSONFloatNumber.Create(CTopo))
  else
    RemoverChaveSeExistir(Result, 'crop_topo');
  if CDir > 0.0001 then
    DefinirOuSubstituir(Result, 'crop_dir', TJSONFloatNumber.Create(CDir))
  else
    RemoverChaveSeExistir(Result, 'crop_dir');
  if CBase > 0.0001 then
    DefinirOuSubstituir(Result, 'crop_base', TJSONFloatNumber.Create(CBase))
  else
    RemoverChaveSeExistir(Result, 'crop_base');

  RaioC := EnsureRange(El.RaioCanto, 0, 50);
  if RaioC <> 0 then
    DefinirOuSubstituir(Result, 'raio_canto', TJSONIntegerNumber.Create(RaioC))
  else
    RemoverChaveSeExistir(Result, 'raio_canto');

  Bril := EnsureRange(El.Brilho, -100, 100);
  if Bril <> 0 then
    DefinirOuSubstituir(Result, 'brilho', TJSONIntegerNumber.Create(Bril))
  else
    RemoverChaveSeExistir(Result, 'brilho');

  Contr := EnsureRange(El.Contraste, -100, 100);
  if Contr <> 0 then
    DefinirOuSubstituir(Result, 'contraste', TJSONIntegerNumber.Create(Contr))
  else
    RemoverChaveSeExistir(Result, 'contraste');

  if Length(El.Pontos) > 0 then
  begin
    JArrPts := TJSONArray.Create;
    for I := 0 to High(El.Pontos) do
    begin
      JPt := TJSONObject.Create;
      JPt.Add('x', El.Pontos[I].X);
      JPt.Add('y', El.Pontos[I].Y);
      JArrPts.Add(JPt);
    end;
    DefinirOuSubstituir(Result, 'pontos', JArrPts);
  end
  else
    RemoverChaveSeExistir(Result, 'pontos');
end;

function JSONParaElementoQuadroLivre(JObj: TJSONObject): TElementoQuadroLivre;
var
  D: TJSONData;
  JArrPts: TJSONArray;
  JPt: TJSONObject;
  I: Integer;
  CEsq, CTopo, CDir, CBase: Double;
begin
  Result := TElementoQuadroLivre.Create;
  Result.Id := LerStr(JObj, 'id', GerarId('ql-'));
  Result.Tipo := StrParaTipoElementoQuadroLivre(LerStr(JObj, 'tipo', 'retangulo'));
  Result.X := LerFloat(JObj, 'x', 80.0);
  Result.Y := LerFloat(JObj, 'y', 80.0);
  Result.Largura := LerFloat(JObj, 'largura', 160.0);
  Result.Altura := LerFloat(JObj, 'altura', 90.0);
  Result.CorBordaHex := LerStr(JObj, 'cor_borda_hex', '');
  Result.CorFundoHex := LerStr(JObj, 'cor_fundo_hex', '');
  Result.Espessura := EnsureRange(LerInt(JObj, 'espessura', 2), 1, 8);
  Result.Texto := LerStr(JObj, 'texto', '');
  Result.ZOrdem := LerInt(JObj, 'z_ordem', 0);
  Result.OrigemId := LerStr(JObj, 'origem_id', '');
  Result.AncoraOrigem := StrParaAncoraQuadroLivre(LerStr(JObj, 'ancora_origem', ''));
  Result.DestinoId := LerStr(JObj, 'destino_id', '');
  Result.AncoraDestino := StrParaAncoraQuadroLivre(LerStr(JObj, 'ancora_destino', ''));
  Result.EstiloConector := StrParaEstiloConectorQL(LerStr(JObj, 'estilo_conector', 'reto'));
  Result.ImagemBase64 := LerStr(JObj, 'imagem_base64', '');
  Result.ImagemMime := LerStr(JObj, 'imagem_mime', '');
  Result.Opacidade := EnsureRange(LerInt(JObj, 'opacidade', 100), 0, 100);
  Result.RotacaoGraus := ((LerInt(JObj, 'rotacao_graus', 0) mod 360) + 360) mod 360;
  Result.EspelharH := LerBool(JObj, 'espelhar_h', False);
  Result.EspelharV := LerBool(JObj, 'espelhar_v', False);
  CEsq := LerFloat(JObj, 'crop_esq', 0.0);
  CTopo := LerFloat(JObj, 'crop_topo', 0.0);
  CDir := LerFloat(JObj, 'crop_dir', 0.0);
  CBase := LerFloat(JObj, 'crop_base', 0.0);
  NormalizarCropElementoQL(CEsq, CTopo, CDir, CBase);
  Result.CropEsq := CEsq;
  Result.CropTopo := CTopo;
  Result.CropDir := CDir;
  Result.CropBase := CBase;
  Result.RaioCanto := EnsureRange(LerInt(JObj, 'raio_canto', 0), 0, 50);
  Result.Brilho := EnsureRange(LerInt(JObj, 'brilho', 0), -100, 100);
  Result.Contraste := EnsureRange(LerInt(JObj, 'contraste', 0), -100, 100);

  D := JObj.Find('pontos');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrPts := TJSONArray(D);
    for I := 0 to JArrPts.Count - 1 do
      if JArrPts.Items[I].JSONType = jtObject then
      begin
        JPt := TJSONObject(JArrPts.Items[I]);
        Result.AdicionarPonto(LerFloat(JPt, 'x', 0.0), LerFloat(JPt, 'y', 0.0));
      end;
  end;

  CapturarCamposExtras(JObj, Result.CamposExtras, [
    'id', 'tipo', 'x', 'y', 'largura', 'altura',
    'cor_borda_hex', 'cor_fundo_hex', 'espessura', 'texto', 'z_ordem', 'pontos',
    'origem_id', 'ancora_origem', 'destino_id', 'ancora_destino', 'estilo_conector',
    'imagem_base64', 'imagem_mime', 'opacidade', 'rotacao_graus', 'espelhar_h', 'espelhar_v',
    'crop_esq', 'crop_topo', 'crop_dir', 'crop_base',
    'raio_canto', 'brilho', 'contraste'
  ]);
end;

function CasoParaJSON(Caso: TCaso): TJSONObject;
var
  JArrComps, JArrLinhas, JArrPos, JArrNotas: TJSONArray;
  JArrQueixas, JArrPinpoints, JArrInterv, JArrQuadroLivre: TJSONArray;
  I: Integer;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(Caso.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'id', TJSONString.Create(Caso.Id));
  DefinirOuSubstituir(Result, 'codigo', TJSONString.Create(Caso.Codigo));
  DefinirOuSubstituir(Result, 'observacoes', TJSONString.Create(Caso.Observacoes));
  DefinirOuSubstituir(Result, 'criado_em', TJSONString.Create(Caso.CriadoEm));

  JArrComps := TJSONArray.Create;
  for I := 0 to Caso.Comportamentos.Count - 1 do
    JArrComps.Add(ComportamentoParaJSON(Caso.Comportamentos[I]));
  DefinirOuSubstituir(Result, 'comportamentos', JArrComps);

  JArrLinhas := TJSONArray.Create;
  for I := 0 to Caso.Linhas.Count - 1 do
    JArrLinhas.Add(LinhaParaJSON(Caso.Linhas[I]));
  DefinirOuSubstituir(Result, 'linhas', JArrLinhas);

  JArrPos := TJSONArray.Create;
  for I := 0 to Caso.PosicoesGrafo.Count - 1 do
    JArrPos.Add(PosicaoParaJSON(Caso.PosicoesGrafo[I]));
  DefinirOuSubstituir(Result, 'posicoes_grafo', JArrPos);

  JArrNotas := TJSONArray.Create;
  for I := 0 to Caso.Notas.Count - 1 do
    JArrNotas.Add(NotaParaJSON(Caso.Notas[I]));
  DefinirOuSubstituir(Result, 'notas_caderno', JArrNotas);

  // Campos opcionais de OBM e Organograma Funcional (gravados apenas quando preenchidos)
  if Caso.QueixasOBM.Count > 0 then
  begin
    JArrQueixas := TJSONArray.Create;
    for I := 0 to Caso.QueixasOBM.Count - 1 do
      JArrQueixas.Add(QueixaOBMParaJSON(Caso.QueixasOBM[I]));
    DefinirOuSubstituir(Result, 'queixas_obm', JArrQueixas);
  end
  else
    RemoverChaveSeExistir(Result, 'queixas_obm');

  if Caso.Pinpoints.Count > 0 then
  begin
    JArrPinpoints := TJSONArray.Create;
    for I := 0 to Caso.Pinpoints.Count - 1 do
      JArrPinpoints.Add(PinpointParaJSON(Caso.Pinpoints[I]));
    DefinirOuSubstituir(Result, 'pinpoints', JArrPinpoints);
  end
  else
    RemoverChaveSeExistir(Result, 'pinpoints');

  if Caso.IntervencoesOBM.Count > 0 then
  begin
    JArrInterv := TJSONArray.Create;
    for I := 0 to Caso.IntervencoesOBM.Count - 1 do
      JArrInterv.Add(IntervencaoOBMParaJSON(Caso.IntervencoesOBM[I]));
    DefinirOuSubstituir(Result, 'intervencoes_obm', JArrInterv);
  end
  else
    RemoverChaveSeExistir(Result, 'intervencoes_obm');

  if Caso.Organograma.TemConteudo then
    DefinirOuSubstituir(Result, 'organograma', OrganogramaParaJSON(Caso.Organograma))
  else
    RemoverChaveSeExistir(Result, 'organograma');

  if Caso.QuadroLivre.Count > 0 then
  begin
    JArrQuadroLivre := TJSONArray.Create;
    for I := 0 to Caso.QuadroLivre.Count - 1 do
      JArrQuadroLivre.Add(ElementoQuadroLivreParaJSON(Caso.QuadroLivre[I]));
    DefinirOuSubstituir(Result, 'quadro_livre', JArrQuadroLivre);
  end
  else
    RemoverChaveSeExistir(Result, 'quadro_livre');
end;

function JSONParaCaso(JObj: TJSONObject): TCaso;
var
  JArrComps, JArrLinhas, JArrPos, JArrNotas: TJSONArray;
  JArrQueixas, JArrPinpoints, JArrInterv, JArrQuadroLivre: TJSONArray;
  D: TJSONData;
  I: Integer;
begin
  Result := TCaso.Create;
  Result.Id := LerStr(JObj, 'id', GerarId('c-'));
  Result.Codigo := LerStr(JObj, 'codigo', '');
  Result.Observacoes := LerStr(JObj, 'observacoes', '');
  Result.CriadoEm := LerStr(JObj, 'criado_em', DataHoraISOAtual);

  D := JObj.Find('comportamentos');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrComps := TJSONArray(D);
    for I := 0 to JArrComps.Count - 1 do
      if JArrComps.Items[I].JSONType = jtObject then
        Result.Comportamentos.Add(JSONParaComportamento(TJSONObject(JArrComps.Items[I])));
  end;

  D := JObj.Find('linhas');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrLinhas := TJSONArray(D);
    for I := 0 to JArrLinhas.Count - 1 do
      if JArrLinhas.Items[I].JSONType = jtObject then
        Result.Linhas.Add(JSONParaLinha(TJSONObject(JArrLinhas.Items[I])));
  end;

  D := JObj.Find('posicoes_grafo');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrPos := TJSONArray(D);
    for I := 0 to JArrPos.Count - 1 do
      if JArrPos.Items[I].JSONType = jtObject then
        Result.PosicoesGrafo.Add(JSONParaPosicao(TJSONObject(JArrPos.Items[I])));
  end;
  Result.InvalidarIndicePosicoes;

  D := JObj.Find('notas_caderno');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrNotas := TJSONArray(D);
    for I := 0 to JArrNotas.Count - 1 do
      if JArrNotas.Items[I].JSONType = jtObject then
        Result.Notas.Add(JSONParaNota(TJSONObject(JArrNotas.Items[I])));
  end;

  D := JObj.Find('queixas_obm');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrQueixas := TJSONArray(D);
    for I := 0 to JArrQueixas.Count - 1 do
      if JArrQueixas.Items[I].JSONType = jtObject then
        Result.QueixasOBM.Add(JSONParaQueixaOBM(TJSONObject(JArrQueixas.Items[I])));
  end;

  D := JObj.Find('pinpoints');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrPinpoints := TJSONArray(D);
    for I := 0 to JArrPinpoints.Count - 1 do
      if JArrPinpoints.Items[I].JSONType = jtObject then
        Result.Pinpoints.Add(JSONParaPinpoint(TJSONObject(JArrPinpoints.Items[I])));
  end;

  D := JObj.Find('intervencoes_obm');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrInterv := TJSONArray(D);
    for I := 0 to JArrInterv.Count - 1 do
      if JArrInterv.Items[I].JSONType = jtObject then
        Result.IntervencoesOBM.Add(JSONParaIntervencaoOBM(TJSONObject(JArrInterv.Items[I])));
  end;

  D := JObj.Find('organograma');
  if (D <> nil) and (D.JSONType = jtObject) then
    JSONParaOrganograma(TJSONObject(D), Result.Organograma);

  D := JObj.Find('quadro_livre');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrQuadroLivre := TJSONArray(D);
    for I := 0 to JArrQuadroLivre.Count - 1 do
      if JArrQuadroLivre.Items[I].JSONType = jtObject then
        Result.QuadroLivre.Add(JSONParaElementoQuadroLivre(TJSONObject(JArrQuadroLivre.Items[I])));
  end;

  CapturarCamposExtras(JObj, Result.CamposExtras, [
    'id', 'codigo', 'observacoes', 'criado_em',
    'comportamentos', 'linhas', 'posicoes_grafo', 'notas_caderno',
    'queixas_obm', 'pinpoints', 'intervencoes_obm', 'organograma', 'quadro_livre'
  ]);
end;

function ConfigParaJSON(Cfg: TConfiguracoes): TJSONObject;
var
  JArrCols: TJSONArray;
  I: Integer;
begin
  Result := TJSONObject.Create;
  AplicarCamposExtras(Cfg.CamposExtras, Result);
  DefinirOuSubstituir(Result, 'tema_escuro', TJSONBoolean.Create(Cfg.TemaEscuro));
  DefinirOuSubstituir(Result, 'snap_grade', TJSONBoolean.Create(Cfg.SnapGrade));
  DefinirOuSubstituir(Result, 'tamanho_grade', TJSONIntegerNumber.Create(Cfg.TamanhoGrade));
  DefinirOuSubstituir(Result, 'ultimo_caso_id', TJSONString.Create(Cfg.UltimoCasoId));
  DefinirOuSubstituir(Result, 'mostrar_minimapa', TJSONBoolean.Create(Cfg.MostrarMinimapa));
  DefinirOuSubstituir(Result, 'caderno_aberto', TJSONBoolean.Create(Cfg.CadernoAberto));
  DefinirOuSubstituir(Result, 'largura_caderno', TJSONIntegerNumber.Create(Cfg.LarguraCaderno));
  DefinirOuSubstituir(Result, 'analises_aberto', TJSONBoolean.Create(Cfg.AnalisesAberto));
  DefinirOuSubstituir(Result, 'largura_analises', TJSONIntegerNumber.Create(Cfg.LarguraAnalises));
  DefinirOuSubstituir(Result, 'mostrar_barra_simbolos', TJSONBoolean.Create(Cfg.MostrarBarraSimbolos));
  DefinirOuSubstituir(Result, 'tamanho_fonte', TJSONIntegerNumber.Create(Cfg.TamanhoFonte));
  DefinirOuSubstituir(Result, 'modo_grafo_solto', TJSONBoolean.Create(Cfg.ModoGrafoSolto));
  if Cfg.RoteamentoOrtogonal then
    DefinirOuSubstituir(Result, 'roteamento_ortogonal', TJSONBoolean.Create(True));

  if Cfg.JanelaSalva then
  begin
    DefinirOuSubstituir(Result, 'janela_salva', TJSONBoolean.Create(True));
    DefinirOuSubstituir(Result, 'janela_x', TJSONIntegerNumber.Create(Cfg.JanelaX));
    DefinirOuSubstituir(Result, 'janela_y', TJSONIntegerNumber.Create(Cfg.JanelaY));
    DefinirOuSubstituir(Result, 'janela_largura', TJSONIntegerNumber.Create(Cfg.JanelaLargura));
    DefinirOuSubstituir(Result, 'janela_altura', TJSONIntegerNumber.Create(Cfg.JanelaAltura));
    DefinirOuSubstituir(Result, 'janela_estado', TJSONString.Create(Cfg.JanelaEstado));
  end;

  JArrCols := TJSONArray.Create;
  for I := 0 to NUM_COLUNAS_TABELA - 1 do
    JArrCols.Add(Cfg.LargurasColunas[I]);
  DefinirOuSubstituir(Result, 'larguras_colunas', JArrCols);
end;

procedure JSONParaConfig(JObj: TJSONObject; Cfg: TConfiguracoes);
var
  D: TJSONData;
  JArrCols: TJSONArray;
  I, Lim: Integer;
begin
  if JObj = nil then Exit;
  // Tema escuro como padrão quando não há preferência salva
  Cfg.TemaEscuro := LerBool(JObj, 'tema_escuro', True);
  Cfg.SnapGrade := LerBool(JObj, 'snap_grade', True);
  Cfg.TamanhoGrade := LerInt(JObj, 'tamanho_grade', 20);
  if Cfg.TamanhoGrade < 5 then Cfg.TamanhoGrade := 20;
  Cfg.UltimoCasoId := LerStr(JObj, 'ultimo_caso_id', '');
  Cfg.MostrarMinimapa := LerBool(JObj, 'mostrar_minimapa', True);
  Cfg.CadernoAberto := LerBool(JObj, 'caderno_aberto', True);
  Cfg.LarguraCaderno := EnsureRange(LerInt(JObj, 'largura_caderno', 340), 220, 720);
  Cfg.AnalisesAberto := LerBool(JObj, 'analises_aberto', True);
  Cfg.LarguraAnalises := EnsureRange(LerInt(JObj, 'largura_analises', 280), 200, 680);
  Cfg.MostrarBarraSimbolos := LerBool(JObj, 'mostrar_barra_simbolos', False);
  Cfg.TamanhoFonte := EnsureRange(LerInt(JObj, 'tamanho_fonte', 10), 9, 16);
  Cfg.ModoGrafoSolto := LerBool(JObj, 'modo_grafo_solto', False);
  Cfg.RoteamentoOrtogonal := LerBool(JObj, 'roteamento_ortogonal', False);

  Cfg.JanelaSalva := LerBool(JObj, 'janela_salva', False);
  Cfg.JanelaX := LerInt(JObj, 'janela_x', 0);
  Cfg.JanelaY := LerInt(JObj, 'janela_y', 0);
  Cfg.JanelaLargura := LerInt(JObj, 'janela_largura', 0);
  Cfg.JanelaAltura := LerInt(JObj, 'janela_altura', 0);
  Cfg.JanelaEstado := LerStr(JObj, 'janela_estado', 'normal');
  if (Cfg.JanelaEstado <> 'normal') and
     (Cfg.JanelaEstado <> 'maximizada') and
     (Cfg.JanelaEstado <> 'tela_cheia') then
    Cfg.JanelaEstado := 'normal';

  D := JObj.Find('larguras_colunas');
  if (D <> nil) and (D.JSONType = jtArray) then
  begin
    JArrCols := TJSONArray(D);
    Lim := Min(NUM_COLUNAS_TABELA - 1, JArrCols.Count - 1);
    for I := 0 to Lim do
      if JArrCols.Items[I].JSONType in [jtNumber] then
        Cfg.LargurasColunas[I] := JArrCols.Items[I].AsInteger;
  end;

  CapturarCamposExtras(JObj, Cfg.CamposExtras, [
    'tema_escuro', 'snap_grade', 'tamanho_grade', 'ultimo_caso_id',
    'mostrar_minimapa', 'caderno_aberto', 'largura_caderno',
    'analises_aberto', 'largura_analises',
    'mostrar_barra_simbolos', 'tamanho_fonte', 'modo_grafo_solto', 'roteamento_ortogonal',
    'janela_salva', 'janela_x', 'janela_y', 'janela_largura', 'janela_altura', 'janela_estado',
    'larguras_colunas'
  ]);
end;

function DocumentoParaJSONString(Doc: TDocumentoAC): UTF8String;
var
  JRoot: TJSONObject;
  JArrCasos: TJSONArray;
  I: Integer;
begin
  Doc.AtualizadoEm := DataHoraISOAtual;
  JRoot := TJSONObject.Create;
  try
    AplicarCamposExtras(Doc.CamposExtras, JRoot);
    DefinirOuSubstituir(JRoot, 'versao_formato', TJSONIntegerNumber.Create(Doc.VersaoFormato));
    DefinirOuSubstituir(JRoot, 'criado_em', TJSONString.Create(Doc.CriadoEm));
    DefinirOuSubstituir(JRoot, 'atualizado_em', TJSONString.Create(Doc.AtualizadoEm));
    DefinirOuSubstituir(JRoot, 'configuracoes', ConfigParaJSON(Doc.Configuracoes));

    JArrCasos := TJSONArray.Create;
    for I := 0 to Doc.Casos.Count - 1 do
      JArrCasos.Add(CasoParaJSON(Doc.Casos[I]));
    DefinirOuSubstituir(JRoot, 'casos', JArrCasos);

    Result := UTF8String(JRoot.FormatJSON([], 2));
  finally
    JRoot.Free;
  end;
end;

function JSONStringParaDocumento(const TextoJSON: UTF8String): TDocumentoAC;
var
  JData, D: TJSONData;
  JRoot: TJSONObject;
  JArrCasos: TJSONArray;
  I: Integer;
  Limpo: string;
begin
  Limpo := string(TextoJSON);
  if (Length(Limpo) >= 3) and
     (Ord(Limpo[1]) = $EF) and (Ord(Limpo[2]) = $BB) and (Ord(Limpo[3]) = $BF) then
    Delete(Limpo, 1, 3);

  if Trim(Limpo) = '' then
    raise EPersistenciaException.Create('Arquivo vazio.');

  JData := nil;
  try
    JData := GetJSON(Limpo);
  except
    on E: Exception do
      raise EPersistenciaException.Create('O arquivo está corrompido ou contém JSON malformado (' + E.Message + ').');
  end;

  try
    if (JData = nil) or (JData.JSONType <> jtObject) then
      raise EPersistenciaException.Create('Estrutura JSON inválida: esperado objeto raiz do BFA.');

    JRoot := TJSONObject(JData);
    Result := TDocumentoAC.Create;
    try
      Result.VersaoFormato := LerInt(JRoot, 'versao_formato', VERSAO_FORMATO_ATUAL);
      Result.CriadoEm := LerStr(JRoot, 'criado_em', DataHoraISOAtual);
      Result.AtualizadoEm := LerStr(JRoot, 'atualizado_em', Result.CriadoEm);

      D := JRoot.Find('configuracoes');
      if (D <> nil) and (D.JSONType = jtObject) then
        JSONParaConfig(TJSONObject(D), Result.Configuracoes);

      D := JRoot.Find('casos');
      if (D <> nil) and (D.JSONType = jtArray) then
      begin
        JArrCasos := TJSONArray(D);
        for I := 0 to JArrCasos.Count - 1 do
          if JArrCasos.Items[I].JSONType = jtObject then
            Result.Casos.Add(JSONParaCaso(TJSONObject(JArrCasos.Items[I])));
      end;

      CapturarCamposExtras(JRoot, Result.CamposExtras,
        ['versao_formato', 'criado_em', 'atualizado_em', 'configuracoes', 'casos']);
    except
      Result.Free;
      raise;
    end;
  finally
    JData.Free;
  end;
end;

function LerTodosBytesArquivo(const Caminho: string): TBytes;
var
  FS: TFileStream;
begin
  Result := nil;
  FS := TFileStream.Create(Caminho, fmOpenRead or fmShareDenyWrite);
  try
    SetLength(Result, FS.Size);
    if FS.Size > 0 then
      FS.ReadBuffer(Result[0], FS.Size);
  finally
    FS.Free;
  end;
end;

function ArquivoEstaCriptografado(const Caminho: string): Boolean;
var
  FS: TFileStream;
  Cabecalho: TBytes;
begin
  Result := False;
  if not FileExists(Caminho) then Exit;
  FS := TFileStream.Create(Caminho, fmOpenRead or fmShareDenyWrite);
  try
    if FS.Size < ACENC_HEADER_SIZE then Exit;
    SetLength(Cabecalho, ACENC_HEADER_SIZE);
    FS.ReadBuffer(Cabecalho[0], ACENC_HEADER_SIZE);
    Result := EhDadosCriptografados(Cabecalho);
  finally
    FS.Free;
  end;
end;

procedure RotacionarBackups(const Caminho: string);
var
  I: Integer;
  Antigo, Novo: string;
begin
  if not FileExists(Caminho) then Exit;

  Antigo := Caminho + '.bak5';
  if FileExists(Antigo) then
    DeleteFile(Antigo);

  for I := 4 downto 1 do
  begin
    Antigo := Caminho + '.bak' + IntToStr(I);
    Novo := Caminho + '.bak' + IntToStr(I + 1);
    if FileExists(Antigo) then
    begin
      if FileExists(Novo) then
        DeleteFile(Novo);
      RenameFile(Antigo, Novo);
    end;
  end;

  Novo := Caminho + '.bak1';
  if FileExists(Novo) then
    DeleteFile(Novo);
  RenameFile(Caminho, Novo);
end;

procedure SalvarDocumento(Doc: TDocumentoAC; const Caminho: string; const SenhaUTF8: UTF8String);
var
  TextoJSON: UTF8String;
  PlainBytes, OutBytes: TBytes;
  TmpPath: string;
  FS: TFileStream;
begin
  TextoJSON := DocumentoParaJSONString(Doc);
  SetLength(PlainBytes, Length(TextoJSON));
  if Length(TextoJSON) > 0 then
    Move(TextoJSON[1], PlainBytes[0], Length(TextoJSON));

  if Length(SenhaUTF8) > 0 then
    OutBytes := CriptografarBytes(PlainBytes, SenhaUTF8)
  else
    OutBytes := PlainBytes;

  TmpPath := Caminho + '.tmp';
  FS := TFileStream.Create(TmpPath, fmCreate);
  try
    if Length(OutBytes) > 0 then
      FS.WriteBuffer(OutBytes[0], Length(OutBytes));
  finally
    FS.Free;
  end;

  RotacionarBackups(Caminho);
  if not RenameFile(TmpPath, Caminho) then
  begin
    DeleteFile(TmpPath);
    raise EPersistenciaException.Create('Falha ao finalizar gravação atômica em: ' + Caminho);
  end;
end;

function CarregarDocumento(const Caminho: string; const SenhaUTF8: UTF8String): TDocumentoAC;
var
  RawBytes, PlainBytes: TBytes;
  TextoJSON: UTF8String;
begin
  if not FileExists(Caminho) then
    raise EPersistenciaException.Create('Arquivo não encontrado: ' + Caminho);

  RawBytes := LerTodosBytesArquivo(Caminho);
  if Length(RawBytes) = 0 then
    raise EPersistenciaException.Create('Arquivo vazio.');

  if EhDadosCriptografados(RawBytes) then
    PlainBytes := DescriptografarBytes(RawBytes, SenhaUTF8)
  else
    PlainBytes := RawBytes;

  // Verificação obrigatória antes de ler @PlainBytes[0]
  if Length(PlainBytes) = 0 then
    raise EPersistenciaException.Create('Arquivo vazio.');

  SetLength(TextoJSON, Length(PlainBytes));
  Move(PlainBytes[0], TextoJSON[1], Length(PlainBytes));
  Result := JSONStringParaDocumento(TextoJSON);
end;

function MesclarCasos(Destino, Origem: TDocumentoAC; SubstituirExistentes: Boolean): Integer;
var
  I, J, IdxExistente: Integer;
  JCaso: TJSONObject;
  CloneCaso: TCaso;
begin
  Result := 0;
  if (Destino = nil) or (Origem = nil) then Exit;

  for I := 0 to Origem.Casos.Count - 1 do
  begin
    IdxExistente := -1;
    for J := 0 to Destino.Casos.Count - 1 do
      if Destino.Casos[J].Id = Origem.Casos[I].Id then
      begin
        IdxExistente := J;
        Break;
      end;

    if (IdxExistente >= 0) and (not SubstituirExistentes) then
      Continue;

    JCaso := CasoParaJSON(Origem.Casos[I]);
    try
      CloneCaso := JSONParaCaso(JCaso);
    finally
      JCaso.Free;
    end;

    if IdxExistente >= 0 then
    begin
      Destino.Casos.Delete(IdxExistente);
      Destino.Casos.Insert(IdxExistente, CloneCaso);
    end
    else
      Destino.Casos.Add(CloneCaso);

    Inc(Result);
  end;
end;

function CasoParaJSONCompacto(Caso: TCaso): string;
var
  JObj: TJSONObject;
begin
  Result := '';
  if Caso = nil then Exit;
  JObj := CasoParaJSON(Caso);
  try
    Result := JObj.AsJSON;
  finally
    JObj.Free;
  end;
end;

procedure SubstituirConteudoCasoPorJSON(CasoDestino: TCaso; const TextoJSON: string);
var
  JData: TJSONData;
  TempCaso: TCaso;
  I: Integer;
begin
  if (CasoDestino = nil) or (Trim(TextoJSON) = '') then Exit;
  JData := GetJSON(TextoJSON);
  try
    if (JData = nil) or (JData.JSONType <> jtObject) then Exit;
    TempCaso := JSONParaCaso(TJSONObject(JData));
    try
      CasoDestino.Id := TempCaso.Id;
      CasoDestino.Codigo := TempCaso.Codigo;
      CasoDestino.Observacoes := TempCaso.Observacoes;
      CasoDestino.CriadoEm := TempCaso.CriadoEm;

      CasoDestino.Comportamentos.Clear;
      TempCaso.Comportamentos.FreeObjects := False;
      for I := 0 to TempCaso.Comportamentos.Count - 1 do
        CasoDestino.Comportamentos.Add(TempCaso.Comportamentos[I]);
      TempCaso.Comportamentos.Clear;

      CasoDestino.Linhas.Clear;
      TempCaso.Linhas.FreeObjects := False;
      for I := 0 to TempCaso.Linhas.Count - 1 do
        CasoDestino.Linhas.Add(TempCaso.Linhas[I]);
      TempCaso.Linhas.Clear;

      CasoDestino.Notas.Clear;
      TempCaso.Notas.FreeObjects := False;
      for I := 0 to TempCaso.Notas.Count - 1 do
        CasoDestino.Notas.Add(TempCaso.Notas[I]);
      TempCaso.Notas.Clear;

      CasoDestino.PosicoesGrafo.Clear;
      TempCaso.PosicoesGrafo.FreeObjects := False;
      for I := 0 to TempCaso.PosicoesGrafo.Count - 1 do
        CasoDestino.PosicoesGrafo.Add(TempCaso.PosicoesGrafo[I]);
      TempCaso.PosicoesGrafo.Clear;

      CasoDestino.QueixasOBM.Clear;
      TempCaso.QueixasOBM.FreeObjects := False;
      for I := 0 to TempCaso.QueixasOBM.Count - 1 do
        CasoDestino.QueixasOBM.Add(TempCaso.QueixasOBM[I]);
      TempCaso.QueixasOBM.Clear;

      CasoDestino.Pinpoints.Clear;
      TempCaso.Pinpoints.FreeObjects := False;
      for I := 0 to TempCaso.Pinpoints.Count - 1 do
        CasoDestino.Pinpoints.Add(TempCaso.Pinpoints[I]);
      TempCaso.Pinpoints.Clear;

      CasoDestino.IntervencoesOBM.Clear;
      TempCaso.IntervencoesOBM.FreeObjects := False;
      for I := 0 to TempCaso.IntervencoesOBM.Count - 1 do
        CasoDestino.IntervencoesOBM.Add(TempCaso.IntervencoesOBM[I]);
      TempCaso.IntervencoesOBM.Clear;

      CasoDestino.Organograma.Limpar;
      TempCaso.Organograma.Nos.FreeObjects := False;
      for I := 0 to TempCaso.Organograma.Nos.Count - 1 do
        CasoDestino.Organograma.Nos.Add(TempCaso.Organograma.Nos[I]);
      TempCaso.Organograma.Nos.Clear;

      TempCaso.Organograma.Arestas.FreeObjects := False;
      for I := 0 to TempCaso.Organograma.Arestas.Count - 1 do
        CasoDestino.Organograma.Arestas.Add(TempCaso.Organograma.Arestas[I]);
      TempCaso.Organograma.Arestas.Clear;

      for I := 0 to TempCaso.Organograma.CamposExtras.Count - 1 do
        CasoDestino.Organograma.CamposExtras.Add(
          TempCaso.Organograma.CamposExtras.Names[I],
          TempCaso.Organograma.CamposExtras.Items[I].Clone);

      CasoDestino.QuadroLivre.Clear;
      TempCaso.QuadroLivre.FreeObjects := False;
      for I := 0 to TempCaso.QuadroLivre.Count - 1 do
        CasoDestino.QuadroLivre.Add(TempCaso.QuadroLivre[I]);
      TempCaso.QuadroLivre.Clear;

      CasoDestino.CamposExtras.Clear;
      for I := 0 to TempCaso.CamposExtras.Count - 1 do
        CasoDestino.CamposExtras.Add(TempCaso.CamposExtras.Names[I], TempCaso.CamposExtras.Items[I].Clone);

      CasoDestino.InvalidarIndicePosicoes;
    finally
      TempCaso.Free;
    end;
  finally
    JData.Free;
  end;
end;

function CaminhoPreferenciasLocais(ParaEscrita: Boolean): string;
var
  DirApp, ArqPortatil, DirCfg, ArqCfg: string;
begin
  DirApp := ExtractFilePath(ParamStr(0));
  ArqPortatil := DirApp + 'bfa.prefs.json';
  DirCfg := IncludeTrailingPathDelimiter(GetAppConfigDir(False));
  ArqCfg := DirCfg + 'bfa.prefs.json';

  if not ParaEscrita then
  begin
    if FileExists(ArqPortatil) then Exit(ArqPortatil);
    if FileExists(ArqCfg) then Exit(ArqCfg);
  end;

  Result := ArqPortatil;
end;

function CarregarPreferenciasLocais(CfgDestino: TConfiguracoes): Boolean;
var
  Caminho: string;
  Bytes: TBytes;
  Texto: UTF8String;
  JData: TJSONData;
begin
  Result := False;
  if CfgDestino = nil then Exit;
  Caminho := CaminhoPreferenciasLocais(False);
  if (Caminho = '') or (not FileExists(Caminho)) then Exit;

  JData := nil;
  try
    Bytes := LerTodosBytesArquivo(Caminho);
    if Length(Bytes) = 0 then Exit;
    SetLength(Texto, Length(Bytes));
    Move(Bytes[0], Texto[1], Length(Bytes));
    JData := GetJSON(string(Texto));
    if (JData <> nil) and (JData.JSONType = jtObject) then
    begin
      JSONParaConfig(TJSONObject(JData), CfgDestino);
      Result := True;
    end;
  except
    // Ignora silenciosamente preferências locais inválidas sem bloquear abertura
    Result := False;
  end;
  JData.Free;
end;

procedure SalvarPreferenciasLocais(CfgOrigem: TConfiguracoes);
var
  JObj: TJSONObject;
  Texto: UTF8String;
  Caminho, TmpPath, DirCfg: string;
  FS: TFileStream;
begin
  if CfgOrigem = nil then Exit;
  JObj := ConfigParaJSON(CfgOrigem);
  try
    Texto := UTF8String(JObj.FormatJSON([], 2));
  finally
    JObj.Free;
  end;

  Caminho := CaminhoPreferenciasLocais(True);
  TmpPath := Caminho + '.tmp';
  try
    FS := TFileStream.Create(TmpPath, fmCreate);
    try
      if Length(Texto) > 0 then
        FS.WriteBuffer(Texto[1], Length(Texto));
    finally
      FS.Free;
    end;
    if FileExists(Caminho) then DeleteFile(Caminho);
    if not RenameFile(TmpPath, Caminho) then
      DeleteFile(TmpPath);
  except
    // Fallback para diretório de configuração do usuário se a pasta do executável for somente leitura
    try
      if FileExists(TmpPath) then DeleteFile(TmpPath);
      DirCfg := IncludeTrailingPathDelimiter(GetAppConfigDir(False));
      ForceDirectories(DirCfg);
      Caminho := DirCfg + 'bfa.prefs.json';
      TmpPath := Caminho + '.tmp';
      FS := TFileStream.Create(TmpPath, fmCreate);
      try
        if Length(Texto) > 0 then
          FS.WriteBuffer(Texto[1], Length(Texto));
      finally
        FS.Free;
      end;
      if FileExists(Caminho) then DeleteFile(Caminho);
      if not RenameFile(TmpPath, Caminho) then
        DeleteFile(TmpPath);
    except
      // Se nenhum local for gravável (ex.: mídia somente leitura), ignora sem erro
    end;
  end;
end;

function QuadroBrancoParaJSONString(CasoQuadro: TCaso; const Titulo: string): UTF8String;
var
  JRoot: TJSONObject;
  JArr: TJSONArray;
  I: Integer;
  TituloFinal: string;
begin
  if CasoQuadro = nil then
    raise EPersistenciaException.Create('Nenhum quadro branco ativo para serializar.');

  TituloFinal := Trim(Titulo);
  if TituloFinal = '' then
    TituloFinal := Trim(CasoQuadro.Codigo);
  if TituloFinal = '' then
    TituloFinal := 'Quadro Branco';

  JRoot := TJSONObject.Create;
  try
    AplicarCamposExtras(CasoQuadro.CamposExtras, JRoot);
    DefinirOuSubstituir(JRoot, 'formato', TJSONString.Create('bfaboard'));
    DefinirOuSubstituir(JRoot, 'versao', TJSONIntegerNumber.Create(1));
    DefinirOuSubstituir(JRoot, 'titulo', TJSONString.Create(TituloFinal));
    DefinirOuSubstituir(JRoot, 'atualizado_em', TJSONString.Create(DataHoraISOAtual));

    JArr := TJSONArray.Create;
    for I := 0 to CasoQuadro.QuadroLivre.Count - 1 do
      JArr.Add(ElementoQuadroLivreParaJSON(CasoQuadro.QuadroLivre[I]));
    DefinirOuSubstituir(JRoot, 'elementos', JArr);

    Result := UTF8String(JRoot.FormatJSON([], 2));
  finally
    JRoot.Free;
  end;
end;

procedure JSONStringParaQuadroBranco(const TextoJSON: UTF8String; CasoDestino: TCaso; out Titulo: string);
var
  Dado, DEls: TJSONData;
  JRoot: TJSONObject;
  JArr: TJSONArray;
  I: Integer;
  FormatoStr: string;
begin
  Titulo := '';
  if CasoDestino = nil then
    raise EPersistenciaException.Create('Destino inválido para carregar quadro branco.');

  Dado := nil;
  try
    Dado := GetJSON(TextoJSON);
  except
    on E: Exception do
      raise EPersistenciaException.Create('JSON inválido no arquivo de quadro branco: ' + E.Message);
  end;

  if (Dado = nil) or (Dado.JSONType <> jtObject) then
  begin
    Dado.Free;
    raise EPersistenciaException.Create('Estrutura raiz inválida no arquivo .bfaboard.');
  end;

  try
    JRoot := TJSONObject(Dado);
    FormatoStr := LowerCase(Trim(LerStr(JRoot, 'formato', '')));
    DEls := JRoot.Find('elementos');
    if (DEls = nil) or (DEls.JSONType <> jtArray) then
      DEls := JRoot.Find('quadro_livre');

    if (FormatoStr <> '') and (FormatoStr <> 'bfaboard') and (DEls = nil) then
      raise EPersistenciaException.Create('Este arquivo não parece ser um quadro branco (.bfaboard).');

    if (DEls = nil) or (DEls.JSONType <> jtArray) then
      raise EPersistenciaException.Create('Arquivo .bfaboard sem lista de elementos.');

    Titulo := Trim(LerStr(JRoot, 'titulo', ''));
    CasoDestino.QuadroLivre.Clear;
    JArr := TJSONArray(DEls);
    for I := 0 to JArr.Count - 1 do
      if JArr.Items[I].JSONType = jtObject then
        CasoDestino.QuadroLivre.Add(JSONParaElementoQuadroLivre(TJSONObject(JArr.Items[I])));

    CapturarCamposExtras(JRoot, CasoDestino.CamposExtras, [
      'formato', 'versao', 'titulo', 'atualizado_em', 'elementos', 'quadro_livre'
    ]);

    if Titulo <> '' then
      CasoDestino.Codigo := Titulo
    else
      CasoDestino.Codigo := 'QUADRO-BRANCO';
  finally
    Dado.Free;
  end;
end;

procedure SalvarQuadroBranco(CasoQuadro: TCaso; const Caminho: string; const Titulo: string);
var
  TextoJSON: UTF8String;
  TmpPath, OldPath: string;
  FS: TFileStream;
  TinhaAntigo: Boolean;
begin
  if Trim(Caminho) = '' then
    raise EPersistenciaException.Create('Caminho de arquivo inválido.');

  TextoJSON := QuadroBrancoParaJSONString(CasoQuadro, Titulo);
  TmpPath := Caminho + '.tmp';
  OldPath := Caminho + '.old';

  FS := TFileStream.Create(TmpPath, fmCreate);
  try
    if Length(TextoJSON) > 0 then
      FS.WriteBuffer(TextoJSON[1], Length(TextoJSON));
  finally
    FS.Free;
  end;

  if RenameFile(TmpPath, Caminho) then
    Exit;

  // Fallback seguro (especialmente Windows, onde RenameFile não sobrescreve destino existente)
  TinhaAntigo := False;
  if FileExists(Caminho) then
  begin
    if FileExists(OldPath) then DeleteFile(OldPath);
    TinhaAntigo := RenameFile(Caminho, OldPath);
  end;

  if not RenameFile(TmpPath, Caminho) then
  begin
    if TinhaAntigo and FileExists(OldPath) then
      RenameFile(OldPath, Caminho);
    DeleteFile(TmpPath);
    raise EPersistenciaException.Create('Falha ao finalizar gravação atômica em: ' + Caminho);
  end;

  if TinhaAntigo and FileExists(OldPath) then
    DeleteFile(OldPath);
end;

procedure CarregarQuadroBranco(const Caminho: string; CasoDestino: TCaso; out Titulo: string);
var
  RawBytes: TBytes;
  TextoJSON: UTF8String;
begin
  if not FileExists(Caminho) then
    raise EPersistenciaException.Create('Arquivo não encontrado: ' + Caminho);

  RawBytes := LerTodosBytesArquivo(Caminho);
  if Length(RawBytes) = 0 then
    raise EPersistenciaException.Create('Arquivo de quadro branco vazio.');

  if EhDadosCriptografados(RawBytes) then
    raise EPersistenciaException.Create('Este arquivo está criptografado (caso clínico BFA) e não é um quadro branco (.bfaboard).');

  SetLength(TextoJSON, Length(RawBytes));
  Move(RawBytes[0], TextoJSON[1], Length(RawBytes));
  JSONStringParaQuadroBranco(TextoJSON, CasoDestino, Titulo);
end;

end.
