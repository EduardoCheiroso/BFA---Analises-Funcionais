unit uModelo;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils, Graphics, Math, fpjson, fgl;

const
  VERSAO_APP_BFA = '1.0.0';
  VERSAO_FORMATO_ATUAL = 1;
  LARGURA_NO_PADRAO = 290.0;
  ALTURA_NO_PADRAO = 175.0;
  LARGURA_BLOCO_SOLTO = 215.0;
  ALTURA_BLOCO_SOLTO = 108.0;
  GAP_BLOCO_SOLTO_X = 48.0;
  LARGURA_NO_ORGANOGRAMA = 200.0;
  ALTURA_NO_ORGANOGRAMA = 96.0;

  NUM_COLUNAS_TABELA = 9;
  LARGURAS_COLUNAS_PADRAO: array[0..NUM_COLUNAS_TABELA - 1] of Integer = (
    50, 104, 118, 165, 230, 230, 230, 118, 200
  );

type
  { TPosicaoNo }
  TPosicaoNo = class
  private
    FLinhaId: string;
    FX: Double;
    FY: Double;
    FLargura: Double;
    FAltura: Double;
    FCamposExtras: TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    property LinhaId: string read FLinhaId write FLinhaId;
    property X: Double read FX write FX;
    property Y: Double read FY write FY;
    property Largura: Double read FLargura write FLargura;
    property Altura: Double read FAltura write FAltura;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TPosicaoNoList = specialize TFPGObjectList<TPosicaoNo>;

  { TComportamento }
  TComportamento = class
  private
    FId: string;
    FNome: string;
    FDefinicaoOperacional: string;
    FCorHex: string;
    FStatus: string;
    FCamposExtras: TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    property Id: string read FId write FId;
    property Nome: string read FNome write FNome;
    property DefinicaoOperacional: string read FDefinicaoOperacional write FDefinicaoOperacional;
    property CorHex: string read FCorHex write FCorHex;
    property Status: string read FStatus write FStatus;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TComportamentoList = specialize TFPGObjectList<TComportamento>;

  TPontoLigacao = record
    X: Double;
    Y: Double;
  end;

  { TLigacaoVisual — detalhes opcionais do conector no grafo (pontos, rótulo, estilo, z-ordem) }
  TLigacaoVisual = class
  private
    FDestinoId: string;
    FModo: string;         // '' (padrão), 'curva', 'ortogonal'
    FRotulo: string;
    FCorHex: string;
    FEspessura: Integer;   // 0 = padrão
    FZOrdem: string;       // '' ou 'frente' | 'tras'
    FCamposExtras: TJSONObject;
  public
    Pontos: array of TPontoLigacao;
    constructor Create;
    destructor Destroy; override;
    function EhPadrao: Boolean;
    procedure LimparPontos;
    property DestinoId: string read FDestinoId write FDestinoId;
    property Modo: string read FModo write FModo;
    property Rotulo: string read FRotulo write FRotulo;
    property CorHex: string read FCorHex write FCorHex;
    property Espessura: Integer read FEspessura write FEspessura;
    property ZOrdem: string read FZOrdem write FZOrdem;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TLigacaoVisualList = specialize TFPGObjectList<TLigacaoVisual>;

  { TLinha }
  TLinha = class
  private
    FId: string;
    FNumeroCurto: Integer;
    FComportamentoId: string;
    FData: string;
    FFase: string;
    FAntecedente: string;
    FResposta: string;
    FConsequencia: string;
    FFuncao: string;
    FOperacaoMotivadora: string;
    FContagem: Integer;
    FLigaSeA: TStringList;
    FLigacoesVisuais: TLigacaoVisualList;
    FObservacoes: string;
    FHistorico: TStringList;
    FCamposExtras: TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    procedure RegistrarHistorico(const Evento: string);
    function TemLigacaoPara(const DestinoId: string): Boolean;
    procedure AdicionarLigacao(const DestinoId: string);
    procedure RemoverLigacao(const DestinoId: string);
    function BuscarLigacaoVisual(const DestinoId: string): TLigacaoVisual;
    function ObterOuCriarLigacaoVisual(const DestinoId: string): TLigacaoVisual;
    procedure LimparLigacaoVisualSePadrao(const DestinoId: string);
    property Id: string read FId write FId;
    property NumeroCurto: Integer read FNumeroCurto write FNumeroCurto;
    property ComportamentoId: string read FComportamentoId write FComportamentoId;
    property Data: string read FData write FData;
    property Fase: string read FFase write FFase;
    property Antecedente: string read FAntecedente write FAntecedente;
    property Resposta: string read FResposta write FResposta;
    property Consequencia: string read FConsequencia write FConsequencia;
    property Funcao: string read FFuncao write FFuncao;
    property OperacaoMotivadora: string read FOperacaoMotivadora write FOperacaoMotivadora;
    property Contagem: Integer read FContagem write FContagem;
    property LigaSeA: TStringList read FLigaSeA;
    property LigacoesVisuais: TLigacaoVisualList read FLigacoesVisuais;
    property Observacoes: string read FObservacoes write FObservacoes;
    property Historico: TStringList read FHistorico;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TLinhaList = specialize TFPGObjectList<TLinha>;

  { TNotaCaderno }
  TNotaCaderno = class
  private
    FId: string;
    FTipo: string;
    FStatus: string;
    FTexto: string;
    FReferencias: TStringList;
    FDataHora: string;
    FCamposExtras: TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    procedure AtualizarReferenciasDoTexto;
    property Id: string read FId write FId;
    property Tipo: string read FTipo write FTipo;
    property Status: string read FStatus write FStatus;
    property Texto: string read FTexto write FTexto;
    property Referencias: TStringList read FReferencias;
    property DataHora: string read FDataHora write FDataHora;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TNotaCadernoList = specialize TFPGObjectList<TNotaCaderno>;

  { TQueixaOBM — mapeamento Queixa -> Evidencia -> Observavel/Medida (OBM) }
  TQueixaOBM = class
  private
    FId: string;
    FQueixa: string;
    FEvidencia: string;
    FObservavelMedida: string;
    FCamposExtras: TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    property Id: string read FId write FId;
    property Queixa: string read FQueixa write FQueixa;
    property Evidencia: string read FEvidencia write FEvidencia;
    property ObservavelMedida: string read FObservavelMedida write FObservavelMedida;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TQueixaOBMList = specialize TFPGObjectList<TQueixaOBM>;

  { TEtapaTimelineOBM — linha do tempo A -> B -> A' (Observar -> Intervir -> Reobservar) }
  TEtapaTimelineOBM = class
  private
    FId: string;
    FFase: string;
    FPeriodo: string;
    FOQueAcontece: string;
    FDadosColetados: string;
    FResponsavel: string;
    FCamposExtras: TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    property Id: string read FId write FId;
    property Fase: string read FFase write FFase;
    property Periodo: string read FPeriodo write FPeriodo;
    property OQueAcontece: string read FOQueAcontece write FOQueAcontece;
    property DadosColetados: string read FDadosColetados write FDadosColetados;
    property Responsavel: string read FResponsavel write FResponsavel;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TTimelineOBMList = specialize TFPGObjectList<TEtapaTimelineOBM>;

  { TPinpoint — alvo comportamental ou produto mensurável em OBM }
  TPinpoint = class
  private
    FId: string;
    FDescricao: string;
    FPessoaFuncao: string;
    FMedidaPossivel: string;
    FImportanciaSistema: string;
    FPrioritario: Boolean;
    FJustificativaPrioridade: string;
    FDefinicaoOperacional: string;
    FUnidadeMedida: string;
    FFonteDados: string;
    FFrequenciaColeta: string;
    FLinhaBase: string;
    FIndicadoresContexto: string;
    FCriterioMelhora: string;
    FManutencaoMelhora: string;
    FIndicadorEfeitoColateral: string;
    FResultadosEsperados: string;
    FTimeline: TTimelineOBMList;
    FCamposExtras: TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    property Id: string read FId write FId;
    property Descricao: string read FDescricao write FDescricao;
    property PessoaFuncao: string read FPessoaFuncao write FPessoaFuncao;
    property MedidaPossivel: string read FMedidaPossivel write FMedidaPossivel;
    property ImportanciaSistema: string read FImportanciaSistema write FImportanciaSistema;
    property Prioritario: Boolean read FPrioritario write FPrioritario;
    property JustificativaPrioridade: string read FJustificativaPrioridade write FJustificativaPrioridade;
    property DefinicaoOperacional: string read FDefinicaoOperacional write FDefinicaoOperacional;
    property UnidadeMedida: string read FUnidadeMedida write FUnidadeMedida;
    property FonteDados: string read FFonteDados write FFonteDados;
    property FrequenciaColeta: string read FFrequenciaColeta write FFrequenciaColeta;
    property LinhaBase: string read FLinhaBase write FLinhaBase;
    property IndicadoresContexto: string read FIndicadoresContexto write FIndicadoresContexto;
    property CriterioMelhora: string read FCriterioMelhora write FCriterioMelhora;
    property ManutencaoMelhora: string read FManutencaoMelhora write FManutencaoMelhora;
    property IndicadorEfeitoColateral: string read FIndicadorEfeitoColateral write FIndicadorEfeitoColateral;
    property ResultadosEsperados: string read FResultadosEsperados write FResultadosEsperados;
    property Timeline: TTimelineOBMList read FTimeline;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TPinpointList = specialize TFPGObjectList<TPinpoint>;

  { TIntervencaoOBM — componente do plano de intervenção organizacional }
  TIntervencaoOBM = class
  private
    FId: string;
    FPinpointId: string;
    FComponente: string;
    FResponsavel: string;
    FMudancaContingencia: string;
    FVerificacaoIntegridade: string;
    FCamposExtras: TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    property Id: string read FId write FId;
    property PinpointId: string read FPinpointId write FPinpointId;
    property Componente: string read FComponente write FComponente;
    property Responsavel: string read FResponsavel write FResponsavel;
    property MudancaContingencia: string read FMudancaContingencia write FMudancaContingencia;
    property VerificacaoIntegridade: string read FVerificacaoIntegridade write FVerificacaoIntegridade;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TIntervencaoOBMList = specialize TFPGObjectList<TIntervencaoOBM>;

  { Tipos enumerados do Organograma Funcional }
  TTipoNoOrganograma = (tnoSetor, tnoFuncao, tnoAtorExterno);
  TSeloOrganograma = (soNenhum, soGargalo, soDuplicacao, soConflito);
  TTipoSetaOrganograma = (tsoTrabalho, tsoInformacao, tsoSupervisao);

  { TNoOrganograma — unidade funcional (setor, função ou ator externo) no organograma }
  TNoOrganograma = class
  private
    FId: string;
    FTitulo: string;
    FDescricao: string;
    FTipoNo: TTipoNoOrganograma;
    FX: Double;
    FY: Double;
    FLargura: Double;
    FAltura: Double;
    FCorHex: string;
    FSelo: TSeloOrganograma;
    FCamposExtras: TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    property Id: string read FId write FId;
    property Titulo: string read FTitulo write FTitulo;
    property Descricao: string read FDescricao write FDescricao;
    property TipoNo: TTipoNoOrganograma read FTipoNo write FTipoNo;
    property X: Double read FX write FX;
    property Y: Double read FY write FY;
    property Largura: Double read FLargura write FLargura;
    property Altura: Double read FAltura write FAltura;
    property CorHex: string read FCorHex write FCorHex;
    property Selo: TSeloOrganograma read FSelo write FSelo;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TNoOrganogramaList = specialize TFPGObjectList<TNoOrganograma>;

  { TArestaOrganograma — fluxo (trabalho, informação ou supervisão) entre nós do organograma }
  TArestaOrganograma = class
  private
    FId: string;
    FOrigemId: string;
    FDestinoId: string;
    FTipoSeta: TTipoSetaOrganograma;
    FRotulo: string;
    FCamposExtras: TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    property Id: string read FId write FId;
    property OrigemId: string read FOrigemId write FOrigemId;
    property DestinoId: string read FDestinoId write FDestinoId;
    property TipoSeta: TTipoSetaOrganograma read FTipoSeta write FTipoSeta;
    property Rotulo: string read FRotulo write FRotulo;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TArestaOrganogramaList = specialize TFPGObjectList<TArestaOrganograma>;

  { TOrganogramaFuncional — contêiner de nós e arestas do organograma no nível do caso }
  TOrganogramaFuncional = class
  private
    FNos: TNoOrganogramaList;
    FArestas: TArestaOrganogramaList;
    FCamposExtras: TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Limpar;
    function TemConteudo: Boolean;
    function BuscarNoPorId(const AId: string): TNoOrganograma;
    procedure RemoverNoPorId(const AId: string);
    function BuscarArestaPorId(const AId: string): TArestaOrganograma;
    procedure RemoverArestaPorId(const AId: string);
    property Nos: TNoOrganogramaList read FNos;
    property Arestas: TArestaOrganogramaList read FArestas;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  { Tipos enumerados do Quadro Livre (estilo Miro/Excalidraw) }
  TTipoElementoQuadroLivre = (
    teqRetangulo,
    teqElipse,
    teqSeta,
    teqTexto,
    teqTracoLivre,
    teqPostIt,
    teqImagem
  );

  TAncoraQuadroLivre = (
    ancNenhuma,
    ancTopo,
    ancBase,
    ancEsquerda,
    ancDireita
  );

  TEstiloConectorQL = (
    ecqReto,
    ecqOrtogonal
  );

  TPontoQuadroLivre = TPontoLigacao;

  { TElementoQuadroLivre — primitiva vetorial independente no Quadro Livre }
  TElementoQuadroLivre = class
  private
    FId: string;
    FTipo: TTipoElementoQuadroLivre;
    FX: Double;
    FY: Double;
    FLargura: Double;
    FAltura: Double;
    FCorBordaHex: string;
    FCorFundoHex: string;
    FEspessura: Integer;
    FTexto: string;
    FZOrdem: Integer;
    FOrigemId: string;
    FAncoraOrigem: TAncoraQuadroLivre;
    FDestinoId: string;
    FAncoraDestino: TAncoraQuadroLivre;
    FEstiloConector: TEstiloConectorQL;
    FImagemBase64: string;
    FImagemMime: string;
    FOpacidade: Integer;
    FRotacaoGraus: Integer;
    FEspelharH: Boolean;
    FEspelharV: Boolean;
    FCropEsq: Double;
    FCropTopo: Double;
    FCropDir: Double;
    FCropBase: Double;
    FRaioCanto: Integer;
    FBrilho: Integer;
    FContraste: Integer;
    FCamposExtras: TJSONObject;
  public
    Pontos: array of TPontoQuadroLivre;
    constructor Create;
    destructor Destroy; override;
    procedure LimparPontos;
    procedure AdicionarPonto(AX, AY: Double);
    procedure NormalizarTracoLivre;
    procedure ObterRetanguloMundo(out MinX, MinY, MaxX, MaxY: Double);
    property Id: string read FId write FId;
    property Tipo: TTipoElementoQuadroLivre read FTipo write FTipo;
    property X: Double read FX write FX;
    property Y: Double read FY write FY;
    property Largura: Double read FLargura write FLargura;
    property Altura: Double read FAltura write FAltura;
    property CorBordaHex: string read FCorBordaHex write FCorBordaHex;
    property CorFundoHex: string read FCorFundoHex write FCorFundoHex;
    property Espessura: Integer read FEspessura write FEspessura;
    property Texto: string read FTexto write FTexto;
    property ZOrdem: Integer read FZOrdem write FZOrdem;
    property OrigemId: string read FOrigemId write FOrigemId;
    property AncoraOrigem: TAncoraQuadroLivre read FAncoraOrigem write FAncoraOrigem;
    property DestinoId: string read FDestinoId write FDestinoId;
    property AncoraDestino: TAncoraQuadroLivre read FAncoraDestino write FAncoraDestino;
    property EstiloConector: TEstiloConectorQL read FEstiloConector write FEstiloConector;
    property ImagemBase64: string read FImagemBase64 write FImagemBase64;
    property ImagemMime: string read FImagemMime write FImagemMime;
    property Opacidade: Integer read FOpacidade write FOpacidade;
    property RotacaoGraus: Integer read FRotacaoGraus write FRotacaoGraus;
    property EspelharH: Boolean read FEspelharH write FEspelharH;
    property EspelharV: Boolean read FEspelharV write FEspelharV;
    property CropEsq: Double read FCropEsq write FCropEsq;
    property CropTopo: Double read FCropTopo write FCropTopo;
    property CropDir: Double read FCropDir write FCropDir;
    property CropBase: Double read FCropBase write FCropBase;
    property RaioCanto: Integer read FRaioCanto write FRaioCanto;
    property Brilho: Integer read FBrilho write FBrilho;
    property Contraste: Integer read FContraste write FContraste;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TElementoQuadroLivreList = specialize TFPGObjectList<TElementoQuadroLivre>;

  { TCaso }
  TCaso = class
  private
    FId: string;
    FCodigo: string;
    FObservacoes: string;
    FCriadoEm: string;
    FComportamentos: TComportamentoList;
    FLinhas: TLinhaList;
    FNotas: TNotaCadernoList;
    FPosicoesGrafo: TPosicaoNoList;
    FQueixasOBM: TQueixaOBMList;
    FPinpoints: TPinpointList;
    FIntervencoesOBM: TIntervencaoOBMList;
    FOrganograma: TOrganogramaFuncional;
    FQuadroLivre: TElementoQuadroLivreList;
    FIndicePosicoes: TStringList;
    FIndiceSujo: Boolean;
    FCamposExtras: TJSONObject;
    procedure GarantirIndicePosicoes;
  public
    constructor Create;
    destructor Destroy; override;
    procedure InvalidarIndicePosicoes;
    function ProximoNumeroCurto: Integer;
    function BuscarComportamentoPorId(const AId: string): TComportamento;
    function BuscarComportamentoPorNome(const ANome: string): TComportamento;
    function BuscarLinhaPorId(const AId: string): TLinha;
    function BuscarLinhaPorNumero(ANumero: Integer): TLinha;
    function BuscarPosicaoPorLinhaId(const AChave: string): TPosicaoNo;
    function ObterOuCriarPosicao(const ALinhaId: string): TPosicaoNo;
    function ObterOuCriarPosicaoBlocoSolto(const ALinhaId, Parte: string): TPosicaoNo;
    function LinhaTemPosicoesSoltas(const ALinhaId: string): Boolean;
    procedure GarantirPosicoesSoltasLinha(const ALinhaId: string);
    procedure ReunirPosicoesSoltasLinha(const ALinhaId: string);
    procedure RemoverPosicoesSoltasLinha(const ALinhaId: string);
    procedure RemoverLinhaPorId(const AId: string);
    procedure RemoverComportamentoPorId(const AId: string);
    function BuscarQueixaOBMPorId(const AId: string): TQueixaOBM;
    procedure RemoverQueixaOBMPorId(const AId: string);
    function BuscarPinpointPorId(const AId: string): TPinpoint;
    procedure RemoverPinpointPorId(const AId: string);
    function BuscarIntervencaoOBMPorId(const AId: string): TIntervencaoOBM;
    procedure RemoverIntervencaoOBMPorId(const AId: string);
    function BuscarElementoQuadroLivrePorId(const AId: string): TElementoQuadroLivre;
    procedure RemoverElementoQuadroLivrePorId(const AId: string);
    function ProximoZOrdemQuadroLivre: Integer;
    function FormariaCiclo(const OrigemId, DestinoId: string): Boolean;
    function DuplicarLinha(Origem: TLinha; OffsetX, OffsetY: Double; ModoSolto: Boolean): TLinha;
    property Id: string read FId write FId;
    property Codigo: string read FCodigo write FCodigo;
    property Observacoes: string read FObservacoes write FObservacoes;
    property CriadoEm: string read FCriadoEm write FCriadoEm;
    property Comportamentos: TComportamentoList read FComportamentos;
    property Linhas: TLinhaList read FLinhas;
    property Notas: TNotaCadernoList read FNotas;
    property PosicoesGrafo: TPosicaoNoList read FPosicoesGrafo;
    property QueixasOBM: TQueixaOBMList read FQueixasOBM;
    property Pinpoints: TPinpointList read FPinpoints;
    property IntervencoesOBM: TIntervencaoOBMList read FIntervencoesOBM;
    property Organograma: TOrganogramaFuncional read FOrganograma;
    property QuadroLivre: TElementoQuadroLivreList read FQuadroLivre;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  TCasoList = specialize TFPGObjectList<TCaso>;

  { TConfiguracoes }
  TConfiguracoes = class
  private
    FTemaEscuro: Boolean;
    FSnapGrade: Boolean;
    FTamanhoGrade: Integer;
    FUltimoCasoId: string;
    FMostrarMinimapa: Boolean;
    FCadernoAberto: Boolean;
    FLarguraCaderno: Integer;
    FAnalisesAberto: Boolean;
    FLarguraAnalises: Integer;
    FMostrarBarraSimbolos: Boolean;
    FTamanhoFonte: Integer;
    FModoGrafoSolto: Boolean;
    FRoteamentoOrtogonal: Boolean;
    FJanelaSalva: Boolean;
    FJanelaX: Integer;
    FJanelaY: Integer;
    FJanelaLargura: Integer;
    FJanelaAltura: Integer;
    FJanelaEstado: string;
    FLargurasColunas: array[0..NUM_COLUNAS_TABELA - 1] of Integer;
    FCamposExtras: TJSONObject;
    function GetLarguraColuna(Index: Integer): Integer;
    procedure SetLarguraColuna(Index: Integer; AValue: Integer);
  public
    constructor Create;
    destructor Destroy; override;
    procedure CopiarPreferenciasDe(Origem: TConfiguracoes);
    property TemaEscuro: Boolean read FTemaEscuro write FTemaEscuro;
    property SnapGrade: Boolean read FSnapGrade write FSnapGrade;
    property TamanhoGrade: Integer read FTamanhoGrade write FTamanhoGrade;
    property UltimoCasoId: string read FUltimoCasoId write FUltimoCasoId;
    property MostrarMinimapa: Boolean read FMostrarMinimapa write FMostrarMinimapa;
    property CadernoAberto: Boolean read FCadernoAberto write FCadernoAberto;
    property LarguraCaderno: Integer read FLarguraCaderno write FLarguraCaderno;
    property AnalisesAberto: Boolean read FAnalisesAberto write FAnalisesAberto;
    property LarguraAnalises: Integer read FLarguraAnalises write FLarguraAnalises;
    property MostrarBarraSimbolos: Boolean read FMostrarBarraSimbolos write FMostrarBarraSimbolos;
    property TamanhoFonte: Integer read FTamanhoFonte write FTamanhoFonte;
    property ModoGrafoSolto: Boolean read FModoGrafoSolto write FModoGrafoSolto;
    property RoteamentoOrtogonal: Boolean read FRoteamentoOrtogonal write FRoteamentoOrtogonal;
    property JanelaSalva: Boolean read FJanelaSalva write FJanelaSalva;
    property JanelaX: Integer read FJanelaX write FJanelaX;
    property JanelaY: Integer read FJanelaY write FJanelaY;
    property JanelaLargura: Integer read FJanelaLargura write FJanelaLargura;
    property JanelaAltura: Integer read FJanelaAltura write FJanelaAltura;
    property JanelaEstado: string read FJanelaEstado write FJanelaEstado;
    property LargurasColunas[Index: Integer]: Integer read GetLarguraColuna write SetLarguraColuna;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

  { TDocumentoAC }
  TDocumentoAC = class
  private
    FVersaoFormato: Integer;
    FCriadoEm: string;
    FAtualizadoEm: string;
    FConfiguracoes: TConfiguracoes;
    FCasos: TCasoList;
    FCamposExtras: TJSONObject;
  public
    constructor Create;
    destructor Destroy; override;
    function BuscarCasoPorId(const AId: string): TCaso;
    property VersaoFormato: Integer read FVersaoFormato write FVersaoFormato;
    property CriadoEm: string read FCriadoEm write FCriadoEm;
    property AtualizadoEm: string read FAtualizadoEm write FAtualizadoEm;
    property Configuracoes: TConfiguracoes read FConfiguracoes;
    property Casos: TCasoList read FCasos;
    property CamposExtras: TJSONObject read FCamposExtras;
  end;

function GerarId(const Prefixo: string): string;
function DataHoraISOAtual: string;
function DataAtualISO: string;
function HexParaCor(const Hex: string; Padrao: TColor = $00D86F1D): TColor;
function CorParaHex(Cor: TColor): string;
function CorTextoContraste(Fundo: TColor): TColor;
procedure ExtrairReferenciasTexto(const Texto: string; Destino: TStrings);
function CriarDocumentoInicial: TDocumentoAC;
function NomeTipoNotaAmigavel(const Tipo: string): string;
function NomeStatusNotaAmigavel(const Status: string): string;
function TipoNoOrganogramaParaStr(ATipo: TTipoNoOrganograma): string;
function StrParaTipoNoOrganograma(const S: string): TTipoNoOrganograma;
function NomeTipoNoOrganogramaAmigavel(ATipo: TTipoNoOrganograma): string;
function SeloOrganogramaParaStr(ASelo: TSeloOrganograma): string;
function StrParaSeloOrganograma(const S: string): TSeloOrganograma;
function NomeSeloOrganogramaAmigavel(ASelo: TSeloOrganograma): string;
function TipoSetaOrganogramaParaStr(ATipo: TTipoSetaOrganograma): string;
function StrParaTipoSetaOrganograma(const S: string): TTipoSetaOrganograma;
function NomeTipoSetaOrganogramaAmigavel(ATipo: TTipoSetaOrganograma): string;
function TipoElementoQuadroLivreParaStr(ATipo: TTipoElementoQuadroLivre): string;
function StrParaTipoElementoQuadroLivre(const S: string): TTipoElementoQuadroLivre;
function NomeTipoElementoQuadroLivreAmigavel(ATipo: TTipoElementoQuadroLivre): string;
function AncoraQuadroLivreParaStr(AAncora: TAncoraQuadroLivre): string;
function StrParaAncoraQuadroLivre(const S: string): TAncoraQuadroLivre;
function EstiloConectorQLParaStr(AEstilo: TEstiloConectorQL): string;
function StrParaEstiloConectorQL(const S: string): TEstiloConectorQL;
procedure SepararChavePosicao(const Chave: string; out LinhaBaseId, SufixoParte: string);

// Renderização multiplataforma garantida para sobrescritos da Análise do Comportamento (Sᴰ, S^Δ, Sᴿ⁺, Sᴿ⁻, Sᴾ⁺, Sᴾ⁻)
function ContemSobrescritoAC(const Texto: string): Boolean;
function LarguraTextoAC(ACanvas: TCanvas; const Texto: string): Integer;
procedure DesenharTextoAC(ACanvas: TCanvas; X, Y: Integer; const Texto: string);
function CortarUTF8Seguro(const S: string; MaxBytes: Integer): string;

implementation

uses
  StrUtils;

type
  TTokenSobrescritoAC = record
    Padrao: string;
    BaseTxt: string;
    SuperTxt: string;
  end;

const
  TOKENS_SOBRESCRITO_AC: array[0..5] of TTokenSobrescritoAC = (
    (Padrao: 'Sᴿ⁺'; BaseTxt: 'S'; SuperTxt: 'R+'),
    (Padrao: 'Sᴿ⁻'; BaseTxt: 'S'; SuperTxt: 'R-'),
    (Padrao: 'Sᴾ⁺'; BaseTxt: 'S'; SuperTxt: 'P+'),
    (Padrao: 'Sᴾ⁻'; BaseTxt: 'S'; SuperTxt: 'P-'),
    (Padrao: 'S^Δ'; BaseTxt: 'S'; SuperTxt: 'Δ'),
    (Padrao: 'Sᴰ';  BaseTxt: 'S'; SuperTxt: 'D')
  );

function ContemSobrescritoAC(const Texto: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  if Texto = '' then Exit;
  for I := Low(TOKENS_SOBRESCRITO_AC) to High(TOKENS_SOBRESCRITO_AC) do
    if Pos(TOKENS_SOBRESCRITO_AC[I].Padrao, Texto) > 0 then
      Exit(True);
end;

function MedirOuDesenharTextoAC(ACanvas: TCanvas; X, Y: Integer; const Texto: string; Desenhar: Boolean): Integer;
var
  PosAtual, Len, K, MelhorPos, MelhorIdx, TamOrig, TamSuper, OffsetSuperY: Integer;
  Trecho: string;
begin
  if Texto = '' then Exit(0);
  if not ContemSobrescritoAC(Texto) then
  begin
    if Desenhar then
      ACanvas.TextOut(X, Y, Texto);
    Exit(ACanvas.TextWidth(Texto));
  end;

  Result := 0;
  TamOrig := ACanvas.Font.Size;
  if TamOrig <= 0 then TamOrig := 10;
  TamSuper := Max(6, Round(TamOrig * 0.70));
  OffsetSuperY := -Max(1, Round(ACanvas.TextHeight('S') * 0.12));

  PosAtual := 1;
  Len := Length(Texto);
  while PosAtual <= Len do
  begin
    MelhorPos := MaxInt;
    MelhorIdx := -1;
    for K := Low(TOKENS_SOBRESCRITO_AC) to High(TOKENS_SOBRESCRITO_AC) do
    begin
      Trecho := Copy(Texto, PosAtual, Len - PosAtual + 1);
      if Pos(TOKENS_SOBRESCRITO_AC[K].Padrao, Trecho) > 0 then
      begin
        if (PosAtual + Pos(TOKENS_SOBRESCRITO_AC[K].Padrao, Trecho) - 1) < MelhorPos then
        begin
          MelhorPos := PosAtual + Pos(TOKENS_SOBRESCRITO_AC[K].Padrao, Trecho) - 1;
          MelhorIdx := K;
        end;
      end;
    end;

    if MelhorIdx < 0 then
    begin
      Trecho := Copy(Texto, PosAtual, Len - PosAtual + 1);
      ACanvas.Font.Size := TamOrig;
      if Desenhar then
        ACanvas.TextOut(X + Result, Y, Trecho);
      Inc(Result, ACanvas.TextWidth(Trecho));
      Break;
    end;

    if MelhorPos > PosAtual then
    begin
      Trecho := Copy(Texto, PosAtual, MelhorPos - PosAtual);
      ACanvas.Font.Size := TamOrig;
      if Desenhar then
        ACanvas.TextOut(X + Result, Y, Trecho);
      Inc(Result, ACanvas.TextWidth(Trecho));
    end;

    // Desenha caractere base ('S')
    ACanvas.Font.Size := TamOrig;
    if Desenhar then
      ACanvas.TextOut(X + Result, Y, TOKENS_SOBRESCRITO_AC[MelhorIdx].BaseTxt);
    Inc(Result, ACanvas.TextWidth(TOKENS_SOBRESCRITO_AC[MelhorIdx].BaseTxt));

    // Desenha sobrescrito ('D', 'Δ', 'R+', 'R-', 'P+', 'P-') com fonte reduzida e elevada
    ACanvas.Font.Size := TamSuper;
    if Desenhar then
      ACanvas.TextOut(X + Result, Y + OffsetSuperY, TOKENS_SOBRESCRITO_AC[MelhorIdx].SuperTxt);
    Inc(Result, ACanvas.TextWidth(TOKENS_SOBRESCRITO_AC[MelhorIdx].SuperTxt));
    ACanvas.Font.Size := TamOrig;

    PosAtual := MelhorPos + Length(TOKENS_SOBRESCRITO_AC[MelhorIdx].Padrao);
  end;
  ACanvas.Font.Size := TamOrig;
end;

function LarguraTextoAC(ACanvas: TCanvas; const Texto: string): Integer;
begin
  Result := MedirOuDesenharTextoAC(ACanvas, 0, 0, Texto, False);
end;

procedure DesenharTextoAC(ACanvas: TCanvas; X, Y: Integer; const Texto: string);
begin
  MedirOuDesenharTextoAC(ACanvas, X, Y, Texto, True);
end;

function TamanhoSeqUTF8(B: Byte): Integer;
begin
  if (B and $80) = 0 then Result := 1
  else if (B and $E0) = $C0 then Result := 2
  else if (B and $F0) = $E0 then Result := 3
  else if (B and $F8) = $F0 then Result := 4
  else Result := 1;
end;

function CortarUTF8Seguro(const S: string; MaxBytes: Integer): string;
var
  Lim, InicioChar, TamSeq: Integer;
begin
  if MaxBytes <= 0 then Exit('');
  if Length(S) <= MaxBytes then Exit(S);

  Lim := MaxBytes;
  // Recua se cair no meio de bytes de continuação UTF-8 (10xxxxxx)
  while (Lim > 0) and ((Ord(S[Lim]) and $C0) = $80) do
    Dec(Lim);

  if Lim <= 0 then Exit('');

  // Lim agora aponta para o byte inicial do último caractere considerado
  InicioChar := Lim;
  TamSeq := TamanhoSeqUTF8(Ord(S[InicioChar]));
  if (InicioChar + TamSeq - 1) <= MaxBytes then
    Lim := InicioChar + TamSeq - 1
  else
    Lim := InicioChar - 1; // Caractere multibyte não cabe inteiro em MaxBytes

  if Lim <= 0 then Exit('');
  Result := Copy(S, 1, Lim);
end;

procedure SepararChavePosicao(const Chave: string; out LinhaBaseId, SufixoParte: string);
var
  P: Integer;
begin
  P := Pos('#', Chave);
  if P > 0 then
  begin
    LinhaBaseId := Copy(Chave, 1, P - 1);
    SufixoParte := UpperCase(Copy(Chave, P + 1, MaxInt));
  end
  else
  begin
    LinhaBaseId := Chave;
    SufixoParte := '';
  end;
end;

function GerarId(const Prefixo: string): string;
var
  G: TGUID;
  S: string;
begin
  CreateGUID(G);
  S := LowerCase(GUIDToString(G));
  S := StringReplace(S, '{', '', [rfReplaceAll]);
  S := StringReplace(S, '}', '', [rfReplaceAll]);
  Result := Prefixo + S;
end;

function DataHoraISOAtual: string;
begin
  Result := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now);
end;

function DataAtualISO: string;
begin
  Result := FormatDateTime('yyyy-mm-dd', Date);
end;

function HexParaCor(const Hex: string; Padrao: TColor): TColor;
var
  S: string;
  R, G, B: Byte;
begin
  Result := Padrao;
  S := Trim(Hex);
  if (Length(S) > 0) and (S[1] = '#') then
    Delete(S, 1, 1);
  if Length(S) = 6 then
  begin
    try
      R := StrToInt('$' + Copy(S, 1, 2));
      G := StrToInt('$' + Copy(S, 3, 2));
      B := StrToInt('$' + Copy(S, 5, 2));
      Result := RGBToColor(R, G, B);
    except
      Result := Padrao;
    end;
  end;
end;

function CorParaHex(Cor: TColor): string;
var
  RGBVal: LongInt;
  R, G, B: Byte;
begin
  RGBVal := ColorToRGB(Cor);
  R := Red(RGBVal);
  G := Green(RGBVal);
  B := Blue(RGBVal);
  Result := Format('#%.2X%.2X%.2X', [R, G, B]);
end;

function CorTextoContraste(Fundo: TColor): TColor;
var
  RGBVal: LongInt;
  Lum: Double;
begin
  RGBVal := ColorToRGB(Fundo);
  Lum := 0.299 * Red(RGBVal) + 0.587 * Green(RGBVal) + 0.114 * Blue(RGBVal);
  if Lum > 155 then
    Result := $00202020
  else
    Result := clWhite;
end;

procedure ExtrairReferenciasTexto(const Texto: string; Destino: TStrings);
var
  I, Len, Inicio: Integer;
  Token: string;
begin
  Destino.Clear;
  Len := Length(Texto);
  I := 1;
  while I <= Len do
  begin
    if (Texto[I] = '#') and (I < Len) and (Texto[I + 1] in ['0'..'9']) then
    begin
      Inicio := I;
      Inc(I);
      while (I <= Len) and (Texto[I] in ['0'..'9']) do
        Inc(I);
      Token := Copy(Texto, Inicio, I - Inicio);
      if Destino.IndexOf(Token) < 0 then
        Destino.Add(Token);
    end
    else
      Inc(I);
  end;
end;

function CriarDocumentoInicial: TDocumentoAC;
var
  Caso: TCaso;
begin
  Result := TDocumentoAC.Create;

  // Inicia completamente vazio: um único caso sem nome e sem dados de exemplo
  Caso := TCaso.Create;
  Caso.Id := GerarId('c-');
  Caso.Codigo := '';
  Caso.Observacoes := '';
  Caso.CriadoEm := DataHoraISOAtual;

  Result.Casos.Add(Caso);
  Result.Configuracoes.UltimoCasoId := Caso.Id;
end;

function NomeTipoNotaAmigavel(const Tipo: string): string;
begin
  if Tipo = 'hipotese_funcional' then Result := 'Hipótese funcional'
  else if Tipo = 'ideia' then Result := 'Ideia'
  else if Tipo = 'hipotese_tratamento' then Result := 'Hipótese de tratamento'
  else if Tipo = 'pendencia' then Result := 'Pendência'
  else Result := Tipo;
end;

function NomeStatusNotaAmigavel(const Status: string): string;
begin
  if Status = 'aberta' then Result := 'Aberta'
  else if Status = 'em_teste' then Result := 'Em teste'
  else if Status = 'confirmada' then Result := 'Confirmada'
  else if Status = 'descartada' then Result := 'Descartada'
  else Result := Status;
end;

function TipoNoOrganogramaParaStr(ATipo: TTipoNoOrganograma): string;
begin
  case ATipo of
    tnoSetor: Result := 'setor';
    tnoFuncao: Result := 'funcao';
    tnoAtorExterno: Result := 'ator_externo';
  else
    Result := 'setor';
  end;
end;

function StrParaTipoNoOrganograma(const S: string): TTipoNoOrganograma;
var
  LowS: string;
begin
  LowS := LowerCase(Trim(S));
  if (LowS = 'funcao') or (LowS = 'função') then
    Result := tnoFuncao
  else if (LowS = 'ator_externo') or (LowS = 'ator externo') then
    Result := tnoAtorExterno
  else
    Result := tnoSetor;
end;

function NomeTipoNoOrganogramaAmigavel(ATipo: TTipoNoOrganograma): string;
begin
  case ATipo of
    tnoSetor: Result := 'Setor';
    tnoFuncao: Result := 'Função';
    tnoAtorExterno: Result := 'Ator externo';
  else
    Result := 'Setor';
  end;
end;

function SeloOrganogramaParaStr(ASelo: TSeloOrganograma): string;
begin
  case ASelo of
    soGargalo: Result := 'gargalo';
    soDuplicacao: Result := 'duplicacao';
    soConflito: Result := 'conflito';
  else
    Result := '';
  end;
end;

function StrParaSeloOrganograma(const S: string): TSeloOrganograma;
var
  LowS: string;
begin
  LowS := LowerCase(Trim(S));
  if LowS = 'gargalo' then
    Result := soGargalo
  else if (LowS = 'duplicacao') or (LowS = 'duplicação') then
    Result := soDuplicacao
  else if LowS = 'conflito' then
    Result := soConflito
  else
    Result := soNenhum;
end;

function NomeSeloOrganogramaAmigavel(ASelo: TSeloOrganograma): string;
begin
  case ASelo of
    soGargalo: Result := 'Gargalo';
    soDuplicacao: Result := 'Duplicação';
    soConflito: Result := 'Conflito';
  else
    Result := 'Nenhum';
  end;
end;

function TipoSetaOrganogramaParaStr(ATipo: TTipoSetaOrganograma): string;
begin
  case ATipo of
    tsoTrabalho: Result := 'trabalho';
    tsoInformacao: Result := 'informacao';
    tsoSupervisao: Result := 'supervisao';
  else
    Result := 'trabalho';
  end;
end;

function StrParaTipoSetaOrganograma(const S: string): TTipoSetaOrganograma;
var
  LowS: string;
begin
  LowS := LowerCase(Trim(S));
  if (LowS = 'informacao') or (LowS = 'informação') then
    Result := tsoInformacao
  else if (LowS = 'supervisao') or (LowS = 'supervisão') then
    Result := tsoSupervisao
  else
    Result := tsoTrabalho;
end;

function NomeTipoSetaOrganogramaAmigavel(ATipo: TTipoSetaOrganograma): string;
begin
  case ATipo of
    tsoTrabalho: Result := 'Trabalho';
    tsoInformacao: Result := 'Informação';
    tsoSupervisao: Result := 'Supervisão';
  else
    Result := 'Trabalho';
  end;
end;

function TipoElementoQuadroLivreParaStr(ATipo: TTipoElementoQuadroLivre): string;
begin
  case ATipo of
    teqRetangulo: Result := 'retangulo';
    teqElipse: Result := 'elipse';
    teqSeta: Result := 'seta';
    teqTexto: Result := 'texto';
    teqTracoLivre: Result := 'traco_livre';
    teqPostIt: Result := 'post_it';
    teqImagem: Result := 'imagem';
  else
    Result := 'retangulo';
  end;
end;

function StrParaTipoElementoQuadroLivre(const S: string): TTipoElementoQuadroLivre;
var
  LowS: string;
begin
  LowS := LowerCase(Trim(S));
  if LowS = 'elipse' then
    Result := teqElipse
  else if (LowS = 'seta') or (LowS = 'linha') then
    Result := teqSeta
  else if LowS = 'texto' then
    Result := teqTexto
  else if (LowS = 'traco_livre') or (LowS = 'traço_livre') or (LowS = 'traco') then
    Result := teqTracoLivre
  else if (LowS = 'post_it') or (LowS = 'postit') or (LowS = 'nota') then
    Result := teqPostIt
  else if (LowS = 'imagem') or (LowS = 'image') then
    Result := teqImagem
  else
    Result := teqRetangulo;
end;

function NomeTipoElementoQuadroLivreAmigavel(ATipo: TTipoElementoQuadroLivre): string;
begin
  case ATipo of
    teqRetangulo: Result := 'Retângulo';
    teqElipse: Result := 'Elipse';
    teqSeta: Result := 'Seta';
    teqTexto: Result := 'Texto';
    teqTracoLivre: Result := 'Traço livre';
    teqPostIt: Result := 'Post-it';
    teqImagem: Result := 'Imagem';
  else
    Result := 'Retângulo';
  end;
end;

function AncoraQuadroLivreParaStr(AAncora: TAncoraQuadroLivre): string;
begin
  case AAncora of
    ancTopo: Result := 'topo';
    ancBase: Result := 'base';
    ancEsquerda: Result := 'esquerda';
    ancDireita: Result := 'direita';
  else
    Result := '';
  end;
end;

function StrParaAncoraQuadroLivre(const S: string): TAncoraQuadroLivre;
var
  LowS: string;
begin
  LowS := LowerCase(Trim(S));
  if LowS = 'topo' then
    Result := ancTopo
  else if LowS = 'base' then
    Result := ancBase
  else if LowS = 'esquerda' then
    Result := ancEsquerda
  else if LowS = 'direita' then
    Result := ancDireita
  else
    Result := ancNenhuma;
end;

function EstiloConectorQLParaStr(AEstilo: TEstiloConectorQL): string;
begin
  case AEstilo of
    ecqOrtogonal: Result := 'ortogonal';
  else
    Result := 'reto';
  end;
end;

function StrParaEstiloConectorQL(const S: string): TEstiloConectorQL;
var
  LowS: string;
begin
  LowS := LowerCase(Trim(S));
  if (LowS = 'ortogonal') or (LowS = 'cotovelo') then
    Result := ecqOrtogonal
  else
    Result := ecqReto;
end;

{ TPosicaoNo }

constructor TPosicaoNo.Create;
begin
  inherited Create;
  FX := 60.0;
  FY := 60.0;
  FLargura := LARGURA_NO_PADRAO;
  FAltura := ALTURA_NO_PADRAO;
  FCamposExtras := TJSONObject.Create;
end;

destructor TPosicaoNo.Destroy;
begin
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

{ TComportamento }

constructor TComportamento.Create;
begin
  inherited Create;
  FId := GerarId('b-');
  FCorHex := '#1D6FD8';
  FStatus := 'ativo';
  FCamposExtras := TJSONObject.Create;
end;

destructor TComportamento.Destroy;
begin
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

{ TLigacaoVisual }

constructor TLigacaoVisual.Create;
begin
  inherited Create;
  FDestinoId := '';
  FModo := '';
  FRotulo := '';
  FCorHex := '';
  FEspessura := 0;
  FZOrdem := '';
  Pontos := nil;
  FCamposExtras := TJSONObject.Create;
end;

destructor TLigacaoVisual.Destroy;
begin
  Pontos := nil;
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

function TLigacaoVisual.EhPadrao: Boolean;
begin
  Result := (Length(Pontos) = 0) and (Trim(FModo) = '') and (Trim(FRotulo) = '') and
            (Trim(FCorHex) = '') and (FEspessura <= 0) and (Trim(FZOrdem) = '') and
            ((FCamposExtras = nil) or (FCamposExtras.Count = 0));
end;

procedure TLigacaoVisual.LimparPontos;
begin
  Pontos := nil;
end;

{ TLinha }

constructor TLinha.Create;
begin
  inherited Create;
  FId := GerarId('l-');
  FNumeroCurto := 1;
  FData := DataAtualISO;
  FFase := 'Linha de Base';
  FContagem := 1;
  FLigaSeA := TStringList.Create;
  FLigaSeA.Duplicates := dupIgnore;
  FLigaSeA.Sorted := False;
  FLigacoesVisuais := TLigacaoVisualList.Create(True);
  FHistorico := TStringList.Create;
  FCamposExtras := TJSONObject.Create;
end;

destructor TLinha.Destroy;
begin
  FreeAndNil(FLigaSeA);
  FreeAndNil(FLigacoesVisuais);
  FreeAndNil(FHistorico);
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

procedure TLinha.RegistrarHistorico(const Evento: string);
begin
  FHistorico.Add(DataHoraISOAtual + ' | ' + Evento);
end;

function TLinha.TemLigacaoPara(const DestinoId: string): Boolean;
begin
  Result := FLigaSeA.IndexOf(DestinoId) >= 0;
end;

procedure TLinha.AdicionarLigacao(const DestinoId: string);
begin
  if (DestinoId <> '') and (DestinoId <> FId) and (FLigaSeA.IndexOf(DestinoId) < 0) then
    FLigaSeA.Add(DestinoId);
end;

procedure TLinha.RemoverLigacao(const DestinoId: string);
var
  Idx, I: Integer;
begin
  Idx := FLigaSeA.IndexOf(DestinoId);
  if Idx >= 0 then
    FLigaSeA.Delete(Idx);
  for I := FLigacoesVisuais.Count - 1 downto 0 do
    if FLigacoesVisuais[I].DestinoId = DestinoId then
      FLigacoesVisuais.Delete(I);
end;

function TLinha.BuscarLigacaoVisual(const DestinoId: string): TLigacaoVisual;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FLigacoesVisuais.Count - 1 do
    if FLigacoesVisuais[I].DestinoId = DestinoId then
      Exit(FLigacoesVisuais[I]);
end;

function TLinha.ObterOuCriarLigacaoVisual(const DestinoId: string): TLigacaoVisual;
begin
  Result := BuscarLigacaoVisual(DestinoId);
  if Result <> nil then Exit;
  Result := TLigacaoVisual.Create;
  Result.DestinoId := DestinoId;
  FLigacoesVisuais.Add(Result);
end;

procedure TLinha.LimparLigacaoVisualSePadrao(const DestinoId: string);
var
  I: Integer;
begin
  for I := FLigacoesVisuais.Count - 1 downto 0 do
    if (FLigacoesVisuais[I].DestinoId = DestinoId) and FLigacoesVisuais[I].EhPadrao then
      FLigacoesVisuais.Delete(I);
end;

{ TNotaCaderno }

constructor TNotaCaderno.Create;
begin
  inherited Create;
  FId := GerarId('n-');
  FTipo := 'hipotese_funcional';
  FStatus := 'aberta';
  FDataHora := DataHoraISOAtual;
  FReferencias := TStringList.Create;
  FCamposExtras := TJSONObject.Create;
end;

destructor TNotaCaderno.Destroy;
begin
  FreeAndNil(FReferencias);
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

procedure TNotaCaderno.AtualizarReferenciasDoTexto;
begin
  ExtrairReferenciasTexto(FTexto, FReferencias);
end;

{ TQueixaOBM }

constructor TQueixaOBM.Create;
begin
  inherited Create;
  FId := GerarId('q-');
  FCamposExtras := TJSONObject.Create;
end;

destructor TQueixaOBM.Destroy;
begin
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

{ TEtapaTimelineOBM }

constructor TEtapaTimelineOBM.Create;
begin
  inherited Create;
  FId := GerarId('t-');
  FCamposExtras := TJSONObject.Create;
end;

destructor TEtapaTimelineOBM.Destroy;
begin
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

{ TPinpoint }

constructor TPinpoint.Create;
begin
  inherited Create;
  FId := GerarId('p-');
  FPrioritario := False;
  FTimeline := TTimelineOBMList.Create(True);
  FCamposExtras := TJSONObject.Create;
end;

destructor TPinpoint.Destroy;
begin
  FreeAndNil(FTimeline);
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

{ TIntervencaoOBM }

constructor TIntervencaoOBM.Create;
begin
  inherited Create;
  FId := GerarId('i-');
  FCamposExtras := TJSONObject.Create;
end;

destructor TIntervencaoOBM.Destroy;
begin
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

{ TNoOrganograma }

constructor TNoOrganograma.Create;
begin
  inherited Create;
  FId := GerarId('on-');
  FTipoNo := tnoSetor;
  FX := 60.0;
  FY := 60.0;
  FLargura := LARGURA_NO_ORGANOGRAMA;
  FAltura := ALTURA_NO_ORGANOGRAMA;
  FCorHex := '';
  FSelo := soNenhum;
  FCamposExtras := TJSONObject.Create;
end;

destructor TNoOrganograma.Destroy;
begin
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

{ TArestaOrganograma }

constructor TArestaOrganograma.Create;
begin
  inherited Create;
  FId := GerarId('oa-');
  FTipoSeta := tsoTrabalho;
  FCamposExtras := TJSONObject.Create;
end;

destructor TArestaOrganograma.Destroy;
begin
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

{ TOrganogramaFuncional }

constructor TOrganogramaFuncional.Create;
begin
  inherited Create;
  FNos := TNoOrganogramaList.Create(True);
  FArestas := TArestaOrganogramaList.Create(True);
  FCamposExtras := TJSONObject.Create;
end;

destructor TOrganogramaFuncional.Destroy;
begin
  FreeAndNil(FArestas);
  FreeAndNil(FNos);
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

procedure TOrganogramaFuncional.Limpar;
begin
  FArestas.Clear;
  FNos.Clear;
  FCamposExtras.Clear;
end;

function TOrganogramaFuncional.TemConteudo: Boolean;
begin
  Result := (FNos.Count > 0) or (FArestas.Count > 0) or
            ((FCamposExtras <> nil) and (FCamposExtras.Count > 0));
end;

function TOrganogramaFuncional.BuscarNoPorId(const AId: string): TNoOrganograma;
var
  I: Integer;
begin
  Result := nil;
  if AId = '' then Exit;
  for I := 0 to FNos.Count - 1 do
    if FNos[I].Id = AId then
      Exit(FNos[I]);
end;

procedure TOrganogramaFuncional.RemoverNoPorId(const AId: string);
var
  I: Integer;
begin
  if AId = '' then Exit;
  for I := FArestas.Count - 1 downto 0 do
    if (FArestas[I].OrigemId = AId) or (FArestas[I].DestinoId = AId) then
      FArestas.Delete(I);
  for I := FNos.Count - 1 downto 0 do
    if FNos[I].Id = AId then
      FNos.Delete(I);
end;

function TOrganogramaFuncional.BuscarArestaPorId(const AId: string): TArestaOrganograma;
var
  I: Integer;
begin
  Result := nil;
  if AId = '' then Exit;
  for I := 0 to FArestas.Count - 1 do
    if FArestas[I].Id = AId then
      Exit(FArestas[I]);
end;

procedure TOrganogramaFuncional.RemoverArestaPorId(const AId: string);
var
  I: Integer;
begin
  if AId = '' then Exit;
  for I := FArestas.Count - 1 downto 0 do
    if FArestas[I].Id = AId then
      FArestas.Delete(I);
end;

{ TElementoQuadroLivre }

constructor TElementoQuadroLivre.Create;
begin
  inherited Create;
  FId := GerarId('ql-');
  FTipo := teqRetangulo;
  FX := 80.0;
  FY := 80.0;
  FLargura := 160.0;
  FAltura := 90.0;
  FCorBordaHex := '';
  FCorFundoHex := '';
  FEspessura := 2;
  FTexto := '';
  FZOrdem := 0;
  FOrigemId := '';
  FAncoraOrigem := ancNenhuma;
  FDestinoId := '';
  FAncoraDestino := ancNenhuma;
  FEstiloConector := ecqReto;
  FImagemBase64 := '';
  FImagemMime := '';
  FOpacidade := 100;
  FRotacaoGraus := 0;
  FEspelharH := False;
  FEspelharV := False;
  FCropEsq := 0.0;
  FCropTopo := 0.0;
  FCropDir := 0.0;
  FCropBase := 0.0;
  FRaioCanto := 0;
  FBrilho := 0;
  FContraste := 0;
  SetLength(Pontos, 0);
  FCamposExtras := TJSONObject.Create;
end;

destructor TElementoQuadroLivre.Destroy;
begin
  SetLength(Pontos, 0);
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

procedure TElementoQuadroLivre.LimparPontos;
begin
  SetLength(Pontos, 0);
end;

procedure TElementoQuadroLivre.AdicionarPonto(AX, AY: Double);
var
  N: Integer;
begin
  N := Length(Pontos);
  SetLength(Pontos, N + 1);
  Pontos[N].X := AX;
  Pontos[N].Y := AY;
end;

procedure TElementoQuadroLivre.NormalizarTracoLivre;
var
  I: Integer;
  MinX, MinY, MaxX, MaxY, PX, PY: Double;
begin
  if Length(Pontos) = 0 then Exit;
  MinX := FX + Pontos[0].X;
  MaxX := MinX;
  MinY := FY + Pontos[0].Y;
  MaxY := MinY;
  for I := 1 to High(Pontos) do
  begin
    PX := FX + Pontos[I].X;
    PY := FY + Pontos[I].Y;
    if PX < MinX then MinX := PX;
    if PX > MaxX then MaxX := PX;
    if PY < MinY then MinY := PY;
    if PY > MaxY then MaxY := PY;
  end;
  for I := 0 to High(Pontos) do
  begin
    Pontos[I].X := (FX + Pontos[I].X) - MinX;
    Pontos[I].Y := (FY + Pontos[I].Y) - MinY;
  end;
  FX := MinX;
  FY := MinY;
  FLargura := Max(4.0, MaxX - MinX);
  FAltura := Max(4.0, MaxY - MinY);
end;

procedure TElementoQuadroLivre.ObterRetanguloMundo(out MinX, MinY, MaxX, MaxY: Double);
var
  I: Integer;
  PX, PY: Double;
begin
  if (FTipo = teqTracoLivre) and (Length(Pontos) > 0) then
  begin
    MinX := FX + Pontos[0].X;
    MaxX := MinX;
    MinY := FY + Pontos[0].Y;
    MaxY := MinY;
    for I := 1 to High(Pontos) do
    begin
      PX := FX + Pontos[I].X;
      PY := FY + Pontos[I].Y;
      if PX < MinX then MinX := PX;
      if PX > MaxX then MaxX := PX;
      if PY < MinY then MinY := PY;
      if PY > MaxY then MaxY := PY;
    end;
    Exit;
  end;

  MinX := Min(FX, FX + FLargura);
  MaxX := Max(FX, FX + FLargura);
  MinY := Min(FY, FY + FAltura);
  MaxY := Max(FY, FY + FAltura);
end;

{ TCaso }

constructor TCaso.Create;
begin
  inherited Create;
  FId := GerarId('c-');
  FCriadoEm := DataHoraISOAtual;
  FComportamentos := TComportamentoList.Create(True);
  FLinhas := TLinhaList.Create(True);
  FNotas := TNotaCadernoList.Create(True);
  FPosicoesGrafo := TPosicaoNoList.Create(True);
  FQueixasOBM := TQueixaOBMList.Create(True);
  FPinpoints := TPinpointList.Create(True);
  FIntervencoesOBM := TIntervencaoOBMList.Create(True);
  FOrganograma := TOrganogramaFuncional.Create;
  FQuadroLivre := TElementoQuadroLivreList.Create(True);
  FIndicePosicoes := TStringList.Create;
  FIndicePosicoes.CaseSensitive := True;
  FIndiceSujo := True;
  FCamposExtras := TJSONObject.Create;
end;

destructor TCaso.Destroy;
begin
  FreeAndNil(FIndicePosicoes);
  FreeAndNil(FComportamentos);
  FreeAndNil(FLinhas);
  FreeAndNil(FNotas);
  FreeAndNil(FPosicoesGrafo);
  FreeAndNil(FQueixasOBM);
  FreeAndNil(FPinpoints);
  FreeAndNil(FIntervencoesOBM);
  FreeAndNil(FOrganograma);
  FreeAndNil(FQuadroLivre);
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

procedure TCaso.InvalidarIndicePosicoes;
begin
  FIndiceSujo := True;
end;

procedure TCaso.GarantirIndicePosicoes;
var
  I: Integer;
begin
  if (not FIndiceSujo) and (FIndicePosicoes.Count = FPosicoesGrafo.Count) then
    Exit;
  FIndicePosicoes.Sorted := False;
  FIndicePosicoes.Clear;
  FIndicePosicoes.Capacity := FPosicoesGrafo.Count;
  for I := 0 to FPosicoesGrafo.Count - 1 do
    FIndicePosicoes.AddObject(FPosicoesGrafo[I].LinhaId, FPosicoesGrafo[I]);
  FIndicePosicoes.Sorted := True;
  FIndiceSujo := False;
end;

function TCaso.ProximoNumeroCurto: Integer;
var
  I, MaxN: Integer;
begin
  MaxN := 0;
  for I := 0 to FLinhas.Count - 1 do
    if FLinhas[I].NumeroCurto > MaxN then
      MaxN := FLinhas[I].NumeroCurto;
  Result := MaxN + 1;
end;

function TCaso.BuscarComportamentoPorId(const AId: string): TComportamento;
var
  I: Integer;
begin
  Result := nil;
  if AId = '' then Exit;
  for I := 0 to FComportamentos.Count - 1 do
    if FComportamentos[I].Id = AId then
      Exit(FComportamentos[I]);
end;

function TCaso.BuscarComportamentoPorNome(const ANome: string): TComportamento;
var
  I: Integer;
begin
  Result := nil;
  if Trim(ANome) = '' then Exit;
  for I := 0 to FComportamentos.Count - 1 do
    if SameText(Trim(FComportamentos[I].Nome), Trim(ANome)) then
      Exit(FComportamentos[I]);
end;

function TCaso.BuscarLinhaPorId(const AId: string): TLinha;
var
  I: Integer;
  BaseId, Parte: string;
begin
  Result := nil;
  if AId = '' then Exit;
  SepararChavePosicao(AId, BaseId, Parte);
  for I := 0 to FLinhas.Count - 1 do
    if FLinhas[I].Id = BaseId then
      Exit(FLinhas[I]);
end;

function TCaso.BuscarLinhaPorNumero(ANumero: Integer): TLinha;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FLinhas.Count - 1 do
    if FLinhas[I].NumeroCurto = ANumero then
      Exit(FLinhas[I]);
end;

function TCaso.BuscarPosicaoPorLinhaId(const AChave: string): TPosicaoNo;
var
  Idx, I: Integer;
begin
  Result := nil;
  if AChave = '' then Exit;

  if FPosicoesGrafo.Count > 32 then
  begin
    GarantirIndicePosicoes;
    if FIndicePosicoes.Find(AChave, Idx) then
    begin
      Result := TPosicaoNo(FIndicePosicoes.Objects[Idx]);
      if (Result <> nil) and (Result.LinhaId = AChave) then
        Exit;
      // Caso LinhaId de algum objeto existente tenha sido renomeada diretamente
      FIndiceSujo := True;
      GarantirIndicePosicoes;
      if FIndicePosicoes.Find(AChave, Idx) then
        Exit(TPosicaoNo(FIndicePosicoes.Objects[Idx]));
    end;
    Exit(nil);
  end;

  for I := 0 to FPosicoesGrafo.Count - 1 do
    if FPosicoesGrafo[I].LinhaId = AChave then
      Exit(FPosicoesGrafo[I]);
end;

function TCaso.ObterOuCriarPosicao(const ALinhaId: string): TPosicaoNo;
var
  Col, Row, Idx, I: Integer;
  BaseId, Parte: string;
begin
  Result := BuscarPosicaoPorLinhaId(ALinhaId);
  if Result <> nil then Exit;

  SepararChavePosicao(ALinhaId, BaseId, Parte);
  if Parte <> '' then
    Exit(ObterOuCriarPosicaoBlocoSolto(BaseId, Parte));

  Idx := 0;
  for I := 0 to FLinhas.Count - 1 do
    if FLinhas[I].Id = ALinhaId then
    begin
      Idx := I;
      Break;
    end;

  Col := Idx mod 4;
  Row := Idx div 4;

  Result := TPosicaoNo.Create;
  Result.LinhaId := ALinhaId;
  Result.X := 60.0 + Col * (LARGURA_NO_PADRAO + 70.0);
  Result.Y := 60.0 + Row * (ALTURA_NO_PADRAO + 65.0);
  Result.Largura := LARGURA_NO_PADRAO;
  Result.Altura := ALTURA_NO_PADRAO;
  if (not FIndiceSujo) and (FIndicePosicoes.Sorted) and (FIndicePosicoes.Count = FPosicoesGrafo.Count) then
  begin
    FPosicoesGrafo.Add(Result);
    FIndicePosicoes.AddObject(Result.LinhaId, Result);
  end
  else
  begin
    FPosicoesGrafo.Add(Result);
    FIndiceSujo := True;
  end;
end;

function TCaso.ObterOuCriarPosicaoBlocoSolto(const ALinhaId, Parte: string): TPosicaoNo;
var
  Chave, PUp: string;
  PosBase: TPosicaoNo;
  DeslocIdx: Integer;
begin
  PUp := UpperCase(Trim(Parte));
  Chave := ALinhaId + '#' + PUp;
  Result := BuscarPosicaoPorLinhaId(Chave);
  if Result <> nil then Exit;

  PosBase := ObterOuCriarPosicao(ALinhaId);
  if PUp = 'R' then DeslocIdx := 1
  else if PUp = 'C' then DeslocIdx := 2
  else DeslocIdx := 0;

  Result := TPosicaoNo.Create;
  Result.LinhaId := Chave;
  Result.X := PosBase.X + DeslocIdx * (LARGURA_BLOCO_SOLTO + GAP_BLOCO_SOLTO_X);
  Result.Y := PosBase.Y;
  Result.Largura := LARGURA_BLOCO_SOLTO;
  Result.Altura := ALTURA_BLOCO_SOLTO;
  if (not FIndiceSujo) and (FIndicePosicoes.Sorted) and (FIndicePosicoes.Count = FPosicoesGrafo.Count) then
  begin
    FPosicoesGrafo.Add(Result);
    FIndicePosicoes.AddObject(Result.LinhaId, Result);
  end
  else
  begin
    FPosicoesGrafo.Add(Result);
    FIndiceSujo := True;
  end;
end;

function TCaso.LinhaTemPosicoesSoltas(const ALinhaId: string): Boolean;
begin
  Result := (BuscarPosicaoPorLinhaId(ALinhaId + '#A') <> nil) and
            (BuscarPosicaoPorLinhaId(ALinhaId + '#R') <> nil) and
            (BuscarPosicaoPorLinhaId(ALinhaId + '#C') <> nil);
end;

procedure TCaso.GarantirPosicoesSoltasLinha(const ALinhaId: string);
begin
  ObterOuCriarPosicaoBlocoSolto(ALinhaId, 'A');
  ObterOuCriarPosicaoBlocoSolto(ALinhaId, 'R');
  ObterOuCriarPosicaoBlocoSolto(ALinhaId, 'C');
end;

procedure TCaso.RemoverPosicoesSoltasLinha(const ALinhaId: string);
var
  I: Integer;
  Pref: string;
begin
  Pref := ALinhaId + '#';
  for I := FPosicoesGrafo.Count - 1 downto 0 do
    if Pos(Pref, FPosicoesGrafo[I].LinhaId) = 1 then
      FPosicoesGrafo.Delete(I);
  FIndiceSujo := True;
end;

procedure TCaso.ReunirPosicoesSoltasLinha(const ALinhaId: string);
var
  PosA, PosR, PosCard: TPosicaoNo;
begin
  PosA := BuscarPosicaoPorLinhaId(ALinhaId + '#A');
  PosR := BuscarPosicaoPorLinhaId(ALinhaId + '#R');
  PosCard := ObterOuCriarPosicao(ALinhaId);
  if PosA <> nil then
  begin
    PosCard.X := PosA.X;
    if PosR <> nil then
      PosCard.Y := (PosA.Y + PosR.Y) * 0.5
    else
      PosCard.Y := PosA.Y;
  end;
  RemoverPosicoesSoltasLinha(ALinhaId);
end;

procedure TCaso.RemoverLinhaPorId(const AId: string);
var
  I: Integer;
  Pref: string;
begin
  for I := 0 to FLinhas.Count - 1 do
    FLinhas[I].RemoverLigacao(AId);

  Pref := AId + '#';
  for I := FPosicoesGrafo.Count - 1 downto 0 do
    if (FPosicoesGrafo[I].LinhaId = AId) or (Pos(Pref, FPosicoesGrafo[I].LinhaId) = 1) then
      FPosicoesGrafo.Delete(I);
  FIndiceSujo := True;

  for I := FLinhas.Count - 1 downto 0 do
    if FLinhas[I].Id = AId then
      FLinhas.Delete(I);
end;

procedure TCaso.RemoverComportamentoPorId(const AId: string);
var
  I: Integer;
begin
  for I := 0 to FLinhas.Count - 1 do
    if FLinhas[I].ComportamentoId = AId then
      FLinhas[I].ComportamentoId := '';

  for I := FComportamentos.Count - 1 downto 0 do
    if FComportamentos[I].Id = AId then
      FComportamentos.Delete(I);
end;

function TCaso.BuscarQueixaOBMPorId(const AId: string): TQueixaOBM;
var
  I: Integer;
begin
  Result := nil;
  if AId = '' then Exit;
  for I := 0 to FQueixasOBM.Count - 1 do
    if FQueixasOBM[I].Id = AId then
      Exit(FQueixasOBM[I]);
end;

procedure TCaso.RemoverQueixaOBMPorId(const AId: string);
var
  I: Integer;
begin
  if AId = '' then Exit;
  for I := FQueixasOBM.Count - 1 downto 0 do
    if FQueixasOBM[I].Id = AId then
      FQueixasOBM.Delete(I);
end;

function TCaso.BuscarPinpointPorId(const AId: string): TPinpoint;
var
  I: Integer;
begin
  Result := nil;
  if AId = '' then Exit;
  for I := 0 to FPinpoints.Count - 1 do
    if FPinpoints[I].Id = AId then
      Exit(FPinpoints[I]);
end;

procedure TCaso.RemoverPinpointPorId(const AId: string);
var
  I: Integer;
begin
  if AId = '' then Exit;
  for I := 0 to FIntervencoesOBM.Count - 1 do
    if FIntervencoesOBM[I].PinpointId = AId then
      FIntervencoesOBM[I].PinpointId := '';
  for I := FPinpoints.Count - 1 downto 0 do
    if FPinpoints[I].Id = AId then
      FPinpoints.Delete(I);
end;

function TCaso.BuscarIntervencaoOBMPorId(const AId: string): TIntervencaoOBM;
var
  I: Integer;
begin
  Result := nil;
  if AId = '' then Exit;
  for I := 0 to FIntervencoesOBM.Count - 1 do
    if FIntervencoesOBM[I].Id = AId then
      Exit(FIntervencoesOBM[I]);
end;

procedure TCaso.RemoverIntervencaoOBMPorId(const AId: string);
var
  I: Integer;
begin
  if AId = '' then Exit;
  for I := FIntervencoesOBM.Count - 1 downto 0 do
    if FIntervencoesOBM[I].Id = AId then
      FIntervencoesOBM.Delete(I);
end;

function TCaso.BuscarElementoQuadroLivrePorId(const AId: string): TElementoQuadroLivre;
var
  I: Integer;
begin
  Result := nil;
  if AId = '' then Exit;
  for I := 0 to FQuadroLivre.Count - 1 do
    if FQuadroLivre[I].Id = AId then
      Exit(FQuadroLivre[I]);
end;

procedure TCaso.RemoverElementoQuadroLivrePorId(const AId: string);
var
  I: Integer;
begin
  if AId = '' then Exit;
  for I := 0 to FQuadroLivre.Count - 1 do
  begin
    if FQuadroLivre[I].OrigemId = AId then
    begin
      FQuadroLivre[I].OrigemId := '';
      FQuadroLivre[I].AncoraOrigem := ancNenhuma;
    end;
    if FQuadroLivre[I].DestinoId = AId then
    begin
      FQuadroLivre[I].DestinoId := '';
      FQuadroLivre[I].AncoraDestino := ancNenhuma;
    end;
  end;
  for I := FQuadroLivre.Count - 1 downto 0 do
    if FQuadroLivre[I].Id = AId then
      FQuadroLivre.Delete(I);
end;

function TCaso.ProximoZOrdemQuadroLivre: Integer;
var
  I, MaxZ: Integer;
begin
  MaxZ := 0;
  for I := 0 to FQuadroLivre.Count - 1 do
    if FQuadroLivre[I].ZOrdem > MaxZ then
      MaxZ := FQuadroLivre[I].ZOrdem;
  Result := MaxZ + 1;
end;

function TCaso.FormariaCiclo(const OrigemId, DestinoId: string): Boolean;
var
  Fila, Visitados: TStringList;
  Cabeca, I: Integer;
  AtualId, ProxId: string;
  LAtual: TLinha;
begin
  Result := False;
  if (OrigemId = '') or (DestinoId = '') then Exit;
  if OrigemId = DestinoId then Exit(True);

  // Verifica por busca em largura se OrigemId já é alcançável a partir de DestinoId
  Fila := TStringList.Create;
  Visitados := TStringList.Create;
  try
    Visitados.Sorted := True;
    Visitados.Duplicates := dupIgnore;
    Fila.Add(DestinoId);
    Visitados.Add(DestinoId);

    Cabeca := 0;
    while Cabeca < Fila.Count do
    begin
      AtualId := Fila[Cabeca];
      Inc(Cabeca);
      if AtualId = OrigemId then
        Exit(True);

      LAtual := BuscarLinhaPorId(AtualId);
      if LAtual = nil then Continue;

      for I := 0 to LAtual.LigaSeA.Count - 1 do
      begin
        ProxId := LAtual.LigaSeA[I];
        if ProxId = OrigemId then
          Exit(True);
        if Visitados.IndexOf(ProxId) < 0 then
        begin
          Visitados.Add(ProxId);
          Fila.Add(ProxId);
        end;
      end;
    end;
  finally
    Visitados.Free;
    Fila.Free;
  end;
end;

function TCaso.DuplicarLinha(Origem: TLinha; OffsetX, OffsetY: Double; ModoSolto: Boolean): TLinha;
const
  PARTES: array[0..2] of string = ('A', 'R', 'C');
var
  PosOrig, PosNova, POrigSolto, PNovoSolto: TPosicaoNo;
  P: Integer;
begin
  Result := nil;
  if Origem = nil then Exit;

  Result := TLinha.Create;
  Result.Id := GerarId('l-');
  Result.NumeroCurto := ProximoNumeroCurto;
  Result.ComportamentoId := Origem.ComportamentoId;
  Result.Data := Origem.Data;
  Result.Fase := Origem.Fase;
  Result.Antecedente := Origem.Antecedente;
  Result.Resposta := Origem.Resposta;
  Result.Consequencia := Origem.Consequencia;
  Result.Funcao := Origem.Funcao;
  Result.OperacaoMotivadora := Origem.OperacaoMotivadora;
  Result.Contagem := Origem.Contagem;
  Result.Observacoes := Origem.Observacoes;
  Result.RegistrarHistorico(Format('Duplicada a partir da contingência #%d', [Origem.NumeroCurto]));
  FLinhas.Add(Result);

  PosOrig := ObterOuCriarPosicao(Origem.Id);
  PosNova := ObterOuCriarPosicao(Result.Id);
  PosNova.X := PosOrig.X + OffsetX;
  PosNova.Y := PosOrig.Y + OffsetY;
  PosNova.Largura := PosOrig.Largura;
  PosNova.Altura := PosOrig.Altura;

  if LinhaTemPosicoesSoltas(Origem.Id) then
  begin
    for P := 0 to 2 do
    begin
      POrigSolto := ObterOuCriarPosicaoBlocoSolto(Origem.Id, PARTES[P]);
      PNovoSolto := ObterOuCriarPosicaoBlocoSolto(Result.Id, PARTES[P]);
      PNovoSolto.X := POrigSolto.X + OffsetX;
      PNovoSolto.Y := POrigSolto.Y + OffsetY;
      PNovoSolto.Largura := POrigSolto.Largura;
      PNovoSolto.Altura := POrigSolto.Altura;
    end;
  end
  else if ModoSolto then
    GarantirPosicoesSoltasLinha(Result.Id);
end;

{ TConfiguracoes }

constructor TConfiguracoes.Create;
var
  I: Integer;
begin
  inherited Create;
  // Tema escuro como padrão quando não há preferência salva
  FTemaEscuro := True;
  FSnapGrade := True;
  FTamanhoGrade := 20;
  FMostrarMinimapa := True;
  FCadernoAberto := True;
  FLarguraCaderno := 340;
  FAnalisesAberto := True;
  FLarguraAnalises := 280;
  FMostrarBarraSimbolos := False;
  FTamanhoFonte := 10;
  FModoGrafoSolto := False;
  FRoteamentoOrtogonal := False;
  FJanelaSalva := False;
  FJanelaX := 0;
  FJanelaY := 0;
  FJanelaLargura := 0;
  FJanelaAltura := 0;
  FJanelaEstado := 'normal';
  for I := 0 to NUM_COLUNAS_TABELA - 1 do
    FLargurasColunas[I] := LARGURAS_COLUNAS_PADRAO[I];
  FCamposExtras := TJSONObject.Create;
end;

destructor TConfiguracoes.Destroy;
begin
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

procedure TConfiguracoes.CopiarPreferenciasDe(Origem: TConfiguracoes);
var
  I: Integer;
begin
  if Origem = nil then Exit;
  FTemaEscuro := Origem.TemaEscuro;
  FSnapGrade := Origem.SnapGrade;
  FTamanhoGrade := Origem.TamanhoGrade;
  FMostrarMinimapa := Origem.MostrarMinimapa;
  FCadernoAberto := Origem.CadernoAberto;
  FLarguraCaderno := Origem.LarguraCaderno;
  FAnalisesAberto := Origem.AnalisesAberto;
  FLarguraAnalises := Origem.LarguraAnalises;
  FMostrarBarraSimbolos := Origem.MostrarBarraSimbolos;
  FTamanhoFonte := Origem.TamanhoFonte;
  FModoGrafoSolto := Origem.ModoGrafoSolto;
  FRoteamentoOrtogonal := Origem.RoteamentoOrtogonal;
  FJanelaSalva := Origem.JanelaSalva;
  FJanelaX := Origem.JanelaX;
  FJanelaY := Origem.JanelaY;
  FJanelaLargura := Origem.JanelaLargura;
  FJanelaAltura := Origem.JanelaAltura;
  FJanelaEstado := Origem.JanelaEstado;
  for I := 0 to NUM_COLUNAS_TABELA - 1 do
    FLargurasColunas[I] := Origem.LargurasColunas[I];
end;

function TConfiguracoes.GetLarguraColuna(Index: Integer): Integer;
begin
  if (Index >= 0) and (Index < NUM_COLUNAS_TABELA) then
    Result := FLargurasColunas[Index]
  else
    Result := 120;
end;

procedure TConfiguracoes.SetLarguraColuna(Index: Integer; AValue: Integer);
begin
  if (Index >= 0) and (Index < NUM_COLUNAS_TABELA) then
  begin
    if AValue < 36 then AValue := 36;
    if AValue > 900 then AValue := 900;
    FLargurasColunas[Index] := AValue;
  end;
end;

{ TDocumentoAC }

constructor TDocumentoAC.Create;
begin
  inherited Create;
  FVersaoFormato := VERSAO_FORMATO_ATUAL;
  FCriadoEm := DataHoraISOAtual;
  FAtualizadoEm := FCriadoEm;
  FConfiguracoes := TConfiguracoes.Create;
  FCasos := TCasoList.Create(True);
  FCamposExtras := TJSONObject.Create;
end;

destructor TDocumentoAC.Destroy;
begin
  FreeAndNil(FCasos);
  FreeAndNil(FConfiguracoes);
  FreeAndNil(FCamposExtras);
  inherited Destroy;
end;

function TDocumentoAC.BuscarCasoPorId(const AId: string): TCaso;
var
  I: Integer;
begin
  Result := nil;
  if AId = '' then Exit;
  for I := 0 to FCasos.Count - 1 do
    if FCasos[I].Id = AId then
      Exit(FCasos[I]);
end;

end.
