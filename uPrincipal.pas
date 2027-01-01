unit uPrincipal;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  ComCtrls, Grids, Buttons, Menus, Clipbrd, LCLType, LCLIntf, LResources, Math,
  uModelo, uCripto, uPersistencia, uAnalises, uGrafoCanvas, uQuadroLivreCanvas,
  uExportacao, uAtualizacao;

type
  { TBotaoPlano — botão plano multiplataforma com suporte a sobrescritos AC e temas }
  TBotaoPlano = class(TSpeedButton)
  private
    FTemaEscuro: Boolean;
    FDestaque: Boolean;
    FAtivo: Boolean;
    FSemBorda: Boolean;
    FAlertaHover: Boolean;
    procedure SetTemaEscuro(AValue: Boolean);
    procedure SetDestaque(AValue: Boolean);
    procedure SetAtivo(AValue: Boolean);
    procedure SetSemBorda(AValue: Boolean);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    property TemaEscuro: Boolean read FTemaEscuro write SetTemaEscuro;
    property Destaque: Boolean read FDestaque write SetDestaque;
    property Ativo: Boolean read FAtivo write SetAtivo;
    property SemBorda: Boolean read FSemBorda write SetSemBorda;
    property AlertaHover: Boolean read FAlertaHover write FAlertaHover;
  end;

  { TBotaoFerramentaQB — botão compacto vertical com ícone vetorial para o Quadro Branco }
  TBotaoFerramentaQB = class(TSpeedButton)
  private
    FFerramenta: TFerramentaQuadroLivre;
    FEhAcaoImagem: Boolean;
    FTemaEscuro: Boolean;
    FAtivo: Boolean;
    procedure SetTemaEscuro(AValue: Boolean);
    procedure SetAtivo(AValue: Boolean);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Ferramenta: TFerramentaQuadroLivre read FFerramenta write FFerramenta;
    property EhAcaoImagem: Boolean read FEhAcaoImagem write FEhAcaoImagem;
    property TemaEscuro: Boolean read FTemaEscuro write SetTemaEscuro;
    property Ativo: Boolean read FAtivo write SetAtivo;
  end;

  { TBotaoCorSwatchQB — amostra clicável de cor para barra contextual do Quadro Branco }
  TBotaoCorSwatchQB = class(TSpeedButton)
  private
    FCorHex: string;
    FEhFundo: Boolean;
    FSelecionado: Boolean;
    FTemaEscuro: Boolean;
    procedure SetCorHex(const AValue: string);
    procedure SetSelecionado(AValue: Boolean);
    procedure SetTemaEscuro(AValue: Boolean);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    property CorHex: string read FCorHex write SetCorHex;
    property EhFundo: Boolean read FEhFundo write FEhFundo;
    property Selecionado: Boolean read FSelecionado write SetSelecionado;
    property TemaEscuro: Boolean read FTemaEscuro write SetTemaEscuro;
  end;

  { TFormPrincipal }
  TFormPrincipal = class(TForm)
  private
    FDoc: TDocumentoAC;
    FCasoAtual: TCaso;
    FCaminhoArquivo: string;
    FSenhaAtual: UTF8String;
    FModificado: Boolean;
    FAtualizandoUI: Boolean;
    FJanelaPronta: Boolean;

    // Controle de geometria da janela e tela cheia
    FEmTelaCheia: Boolean;
    FBoundsNormais: TRect;
    FBoundsAntesTelaCheia: TRect;
    FEstadoAntesTelaCheia: TWindowState;
    FEstadoPendenteShow: string;
    FTamanhoCLIAtivo: Boolean;

    // Mapa de índices: linha visível do FGrid (1..N) -> índice real em FCasoAtual.Linhas
    FFiltroIndices: array of Integer;
    FLinhaDiagramaId: string;
    FPinpointSelOBMId: string;
    FDetalhesPinpointSujos: Boolean;
    FAjustandoGridOBM: Boolean;

    // Barra de menus temática + controles de janela no canto superior direito
    FPnlBarraMenu: TPanel;
    FFlowMenusEsq: TFlowPanel;
    FBtnMenuArquivo: TBotaoPlano;
    FBtnMenuCaso: TBotaoPlano;
    FBtnMenuExportar: TBotaoPlano;
    FBtnMenuExibir: TBotaoPlano;
    FBtnMenuAjuda: TBotaoPlano;

    FPnlControlesJanela: TPanel;
    FBtnJanelaMin: TBotaoPlano;
    FBtnJanelaTelaCheia: TBotaoPlano;
    FBtnJanelaFechar: TBotaoPlano;

    // Menus popup acionados pela barra de menus
    FPopArquivo: TPopupMenu;
    FMnuArqNovo: TMenuItem;
    FMnuArqAbrir: TMenuItem;
    FMnuArqSalvar: TMenuItem;
    FMnuArqSalvarComo: TMenuItem;
    FMnuArqMesclar: TMenuItem;
    FMnuArqSenha: TMenuItem;
    FMnuArqSair: TMenuItem;

    FPopCaso: TPopupMenu;
    FMnuCasoNovo: TMenuItem;
    FMnuCasoEditar: TMenuItem;
    FMnuCasoComps: TMenuItem;

    FPopExportar: TPopupMenu;
    FMnuExpCSV: TMenuItem;
    FMnuExpSVG: TMenuItem;
    FMnuExpImg: TMenuItem;
    FMnuExpPDF: TMenuItem;
    FMnuExpMD: TMenuItem;
    FMnuExpDOCX: TMenuItem;
    FMnuExpOrgSVG: TMenuItem;
    FMnuExpOrgImg: TMenuItem;

    FPopExibir: TPopupMenu;
    FMnuExibirTema: TMenuItem;
    FMnuExibirTelaCheia: TMenuItem;
    FMnuExibirCaderno: TMenuItem;
    FMnuExibirAnalises: TMenuItem;
    FMnuExibirSimbolos: TMenuItem;
    FMnuExibirFonte: TMenuItem;
    FMnuFonteItens: array[0..3] of TMenuItem;

    FPopAjuda: TPopupMenu;
    FMnuAjudaComoUsar: TMenuItem;
    FMnuAjudaExemplo: TMenuItem;
    FMnuAjudaSimbolos: TMenuItem;
    FMnuAjudaFormato: TMenuItem;
    FMnuAjudaAtalhos: TMenuItem;
    FMnuAjudaAtualizacoes: TMenuItem;
    FMnuAjudaSobre: TMenuItem;
    FThreadAtualizacao: TThreadVerificarAtualizacao;
    FVerificandoAtualizacao: Boolean;

    // ScrollBox de segurança para janelas abaixo de 900x560
    FScrollJanela: TScrollBox;
    FPnlRaiz: TPanel;

    // Faixa fina do seletor de caso + barra opcional de símbolos
    FFlowBarraCaso: TFlowPanel;
    FPnlGrupoCaso: TPanel;
    FLblCaso: TLabel;
    FCboCasos: TComboBox;
    FLblResumoCaso: TLabel;
    FFlowLinhaSimbolos: TFlowPanel;
    FPnlSepTopo: TPanel;

    // Área central + painel direito retrátil (Caderno de Hipóteses)
    FPnlCorpo: TPanel;
    FPages: TPageControl;
    FSplitDireito: TSplitter;
    FPnlBordaCaderno: TPanel;
    FBtnToggleCadernoBorda: TBotaoPlano;

    FPnlCaderno: TPanel;
    FPnlCadernoHeader: TPanel;
    FLblCadernoTitulo: TLabel;
    FBtnFecharCadernoHeader: TBotaoPlano;
    FLstCaderno: TListBox;
    FPnlCadernoForm: TPanel;
    FFlowCadernoMeta: TFlowPanel;
    FCboTipoNota: TComboBox;
    FCboStatusNota: TComboBox;
    FLblRefsNota: TLabel;
    FFlowSimbolosCaderno: TFlowPanel;
    FMemoNota: TMemo;
    FFlowCadernoBotoes: TFlowPanel;
    FBtnNovaNota: TBotaoPlano;
    FBtnSalvarNota: TBotaoPlano;
    FBtnExcluirNota: TBotaoPlano;

    // Aba 1: Tabela de Contingências
    FTabTabela: TTabSheet;
    FFlowTabelaTopo: TFlowPanel;
    FBtnAddLinha: TBotaoPlano;
    FBtnDelLinha: TBotaoPlano;
    FBtnEditLinha: TBotaoPlano;
    FBtnHistLinha: TBotaoPlano;
    FBtnVerNoGrafo: TBotaoPlano;
    FPnlGrupoFiltroTabela: TPanel;
    FLblFiltro: TLabel;
    FEdtFiltroTexto: TEdit;
    FGrid: TStringGrid;

    // Aba 2: Diagrama A -> R -> C
    FTabDiagrama: TTabSheet;
    FFlowDiagTopo: TFlowPanel;
    FBtnDiagAnt: TBotaoPlano;
    FBtnDiagProx: TBotaoPlano;
    FBtnDiagEditar: TBotaoPlano;
    FBtnDiagGrafo: TBotaoPlano;
    FLblDiagInfo: TLabel;
    FPaintDiagrama: TPaintBox;

    // Aba 3: Análises Retráteis e Grafo Interativo
    FTabGrafo: TTabSheet;
    FPnlBannerClinico: TPanel;
    FLblBannerClinico: TLabel;
    FPnlGrafoCorpo: TPanel;
    FPnlBordaAnalises: TPanel;
    FBtnToggleAnalisesBorda: TBotaoPlano;
    FPnlAnalises: TPanel;
    FPnlAnalisesTopo: TPanel;
    FLblAnalisesTitulo: TLabel;
    FBtnAtualizarAnalises: TBotaoPlano;
    FBtnFecharAnalisesHeader: TBotaoPlano;
    FMemoAnalises: TMemo;
    FSplitAnalises: TSplitter;
    FPnlGrafoDir: TPanel;
    FFlowGrafoToolbar: TFlowPanel;
    FBtnAddLinhaGrafo: TBotaoPlano;
    FBtnModoGrafo: TBotaoPlano;
    FBtnReunirLinha: TBotaoPlano;
    FBtnRoteamentoGrafo: TBotaoPlano;
    FBtnTrajetoAutoGrafo: TBotaoPlano;
    FBtnOrganizarAuto: TBotaoPlano;
    FPopOrganizarGrafo: TPopupMenu;
    FMnuOrgEmCamadas: TMenuItem;
    FMnuOrgLinhaReta: TMenuItem;
    FMnuOrgManterLivre: TMenuItem;
    FBtnAjustarTela: TBotaoPlano;
    FBtnZoomIn: TBotaoPlano;
    FBtnZoomOut: TBotaoPlano;
    FBtnDesfazer: TBotaoPlano;
    FBtnRefazer: TBotaoPlano;
    FChkSnapGrade: TCheckBox;
    FChkMinimapa: TCheckBox;
    FPnlGrupoFiltroComp: TPanel;
    FLblFiltroCompGrafo: TLabel;
    FCboFiltroCompGrafo: TComboBox;
    FPnlGrupoFiltroFase: TPanel;
    FLblFiltroFaseGrafo: TLabel;
    FCboFiltroFaseGrafo: TComboBox;
    FPnlGrupoFiltroTxtGrafo: TPanel;
    FLblFiltroGrafo: TLabel;
    FEdtFiltroGrafo: TEdit;
    FGrafo: TGrafoCanvas;

    // Aba 4: Pinpoints & OBM (OBSERVAR -> INTERVIR -> OBSERVAR)
    FTabOBM: TTabSheet;
    FPnlBannerOBM: TPanel;
    FLblBannerOBM: TLabel;
    FFlowOBMTopo: TFlowPanel;
    FLblOBMResumo: TLabel;
    FBtnOBMDesfazer: TBotaoPlano;
    FBtnOBMRefazer: TBotaoPlano;
    FPagesOBM: TPageControl;

    // Sub-aba 1: Queixas -> Evidências -> Medidas
    FTabOBMQueixas: TTabSheet;
    FFlowOBMQueixasTopo: TFlowPanel;
    FBtnOBMAddQueixa: TBotaoPlano;
    FBtnOBMEditQueixa: TBotaoPlano;
    FBtnOBMDelQueixa: TBotaoPlano;
    FGridOBMQueixas: TStringGrid;

    // Sub-aba 2: Pinpoints & Recorte Prioritário
    FTabOBMPinpoints: TTabSheet;
    FPnlOBMPinCorpo: TPanel;
    FPnlOBMPinLista: TPanel;
    FFlowOBMPinTopo: TFlowPanel;
    FBtnOBMAddPinpoint: TBotaoPlano;
    FBtnOBMEditPinpoint: TBotaoPlano;
    FBtnOBMDupPinpoint: TBotaoPlano;
    FBtnOBMDelPinpoint: TBotaoPlano;
    FGridOBMPinpoints: TStringGrid;
    FSplitOBMPinpoints: TSplitter;
    FPnlOBMPinDetalhe: TPanel;
    FPnlOBMPinDetTopo: TPanel;
    FLblOBMPinDetTitulo: TLabel;
    FLblOBMPinDetStatus: TLabel;
    FBtnOBMSalvarPinDet: TBotaoPlano;
    FBtnOBMReverterPinDet: TBotaoPlano;
    FScrollOBMPinDet: TScrollBox;
    FPnlOBMPinDetConteudo: TPanel;
    FChkPinPrioritario: TCheckBox;
    FMemPinDescricao: TMemo;
    FEdtPinPessoaFuncao: TEdit;
    FEdtPinMedidaPossivel: TEdit;
    FMemPinImportancia: TMemo;
    FMemPinJustificativa: TMemo;
    FMemPinDefOp: TMemo;
    FEdtPinUnidade: TEdit;
    FEdtPinFonteDados: TEdit;
    FEdtPinFrequencia: TEdit;
    FMemPinLinhaBase: TMemo;
    FMemPinIndicadoresCtx: TMemo;
    FMemPinCriterioMelhora: TMemo;
    FEdtPinManutencao: TEdit;
    FMemPinEfeitoColateral: TMemo;
    FMemPinResultadosEsp: TMemo;

    // Sub-aba 3: Timeline A -> B -> A' (do pinpoint selecionado)
    FTabOBMTimeline: TTabSheet;
    FFlowOBMTimelineTopo: TFlowPanel;
    FPnlGrupoOBMPinTimeline: TPanel;
    FLblOBMPinTimeline: TLabel;
    FCboOBMPinpointTimeline: TComboBox;
    FBtnOBMAddEtapa: TBotaoPlano;
    FBtnOBMEditEtapa: TBotaoPlano;
    FBtnOBMDelEtapa: TBotaoPlano;
    FBtnOBMEtapaSubir: TBotaoPlano;
    FBtnOBMEtapaDescer: TBotaoPlano;
    FBtnOBMModeloTimeline: TBotaoPlano;
    FGridOBMTimeline: TStringGrid;

    // Sub-aba 4: Plano de Intervenção
    FTabOBMIntervencao: TTabSheet;
    FFlowOBMIntervTopo: TFlowPanel;
    FBtnOBMAddInterv: TBotaoPlano;
    FBtnOBMEditInterv: TBotaoPlano;
    FBtnOBMDelInterv: TBotaoPlano;
    FGridOBMIntervencoes: TStringGrid;

    // Sub-aba 5: Organograma Funcional
    FTabOBMOrganograma: TTabSheet;
    FFlowOBMOrgTopo: TFlowPanel;
    FBtnOBMOrgAddNo: TBotaoPlano;
    FBtnOBMOrgConectar: TBotaoPlano;
    FBtnOBMOrgEditar: TBotaoPlano;
    FBtnOBMOrgRemover: TBotaoPlano;
    FBtnOBMOrgOrganizar: TBotaoPlano;
    FBtnOBMOrgZoomOut: TBotaoPlano;
    FBtnOBMOrgZoomIn: TBotaoPlano;
    FBtnOBMOrgAjustar: TBotaoPlano;
    FBtnOBMOrgGrade: TBotaoPlano;
    FOrganogramaCanvas: TOrganogramaCanvas;
    FPnlOBMOrgLegenda: TPanel;
    FPaintOBMOrgLegenda: TPaintBox;

    // Quadro Branco independente (aba dedicada estilo Miro/Excalidraw, 100% isolada de FCasoAtual)
    FTabQuadroBranco: TTabSheet;
    FPnlQBTopo: TPanel;
    FBtnQBNovo: TBotaoPlano;
    FBtnQBAbrir: TBotaoPlano;
    FBtnQBSalvar: TBotaoPlano;
    FBtnQBSalvarComo: TBotaoPlano;
    FBtnQBExportar: TBotaoPlano;
    FPopQBExportar: TPopupMenu;
    FBtnQBDesfazer: TBotaoPlano;
    FBtnQBRefazer: TBotaoPlano;
    FLblQBContagem: TLabel;
    FLblQBHintTopo: TLabel;
    FPnlQBProps: TPanel;
    FPnlQBGrupoBorda: TPanel;
    FLblQBBorda: TLabel;
    FBtnsQBBordaCor: array[0..7] of TBotaoCorSwatchQB;
    FBtnQBBordaCustom: TBotaoPlano;
    FPnlQBGrupoFundo: TPanel;
    FLblQBFundo: TLabel;
    FBtnsQBFundoCor: array[0..7] of TBotaoCorSwatchQB;
    FBtnQBFundoCustom: TBotaoPlano;
    FPnlQBGrupoTraco: TPanel;
    FLblQBTraco: TLabel;
    FBtnsQBEsp: array[0..3] of TBotaoPlano;
    FPnlQBGrupoConector: TPanel;
    FBtnQBConReto: TBotaoPlano;
    FBtnQBConOrtogonal: TBotaoPlano;
    FPnlQBGrupoImagem: TPanel;
    FBtnQBRecortar: TBotaoPlano;
    FBtnQBRestaurarCrop: TBotaoPlano;
    FBtnQBCancelarCrop: TBotaoPlano;
    FLblQBCropDica: TLabel;
    FBtnQBGirarEsq: TBotaoPlano;
    FBtnQBGirarDir: TBotaoPlano;
    FBtnQBEspelharH: TBotaoPlano;
    FBtnQBEspelharV: TBotaoPlano;
    FLblQBOpacidade: TLabel;
    FBtnsQBOpacidade: array[0..3] of TBotaoPlano;
    FLblQBCantos: TLabel;
    FBtnQBCantos: TBotaoPlano;
    FPopQBCantos: TPopupMenu;
    FLblQBBrilho: TLabel;
    FBtnQBBrilhoMenos: TBotaoPlano;
    FLblQBBrilhoVal: TLabel;
    FBtnQBBrilhoMais: TBotaoPlano;
    FLblQBContraste: TLabel;
    FBtnQBContrasteMenos: TBotaoPlano;
    FLblQBContrasteVal: TLabel;
    FBtnQBContrasteMais: TBotaoPlano;
    FBtnQBZerarAjustes: TBotaoPlano;
    FPnlQBGrupoAcoes: TPanel;
    FBtnQBTexto: TBotaoPlano;
    FBtnQBDuplicar: TBotaoPlano;
    FBtnQBFrente: TBotaoPlano;
    FBtnQBTras: TBotaoPlano;
    FBtnQBExcluir: TBotaoPlano;
    FPnlQBFerramentas: TPanel;
    FBtnsQBFerramenta: array[0..7] of TBotaoFerramentaQB;
    FBtnQBInserirImagem: TBotaoFerramentaQB;
    FPnlQBCanvasHost: TPanel;
    FCanvasQuadroBrancoIndep: TQuadroLivreCanvas;
    FPnlQBZoom: TPanel;
    FBtnQBGrade: TBotaoPlano;
    FBtnQBSnap: TBotaoPlano;
    FBtnQBZoomOut: TBotaoPlano;
    FBtnQBZoomPct: TBotaoPlano;
    FBtnQBZoomIn: TBotaoPlano;
    FBtnQBAjustar: TBotaoPlano;
    FCasoQuadroBrancoIndep: TCaso;
    FUndoQuadroBranco: TStringList;
    FRedoQuadroBranco: TStringList;
    FCaminhoQuadroBranco: string;
    FTituloQuadroBranco: string;
    FModificadoQuadroBranco: Boolean;

    FStatusBar: TStatusBar;

    procedure CarregarIconeAplicativo;
    procedure ConfigurarGeometriaInicialJanela;
    function ExtrairParametroTamanhoCLI(out LargCLI, AltCLI: Integer): Boolean;
    procedure CapturarGeometriaJanelaParaConfig;
    procedure DefinirTelaCheia(Ativar: Boolean);
    procedure AlternarTelaCheia;
    procedure AjustarAreaRolagemRaiz(Sender: TObject);
    procedure AjustarLimitesPaineisLaterais;
    procedure AjustarLarguraCombo(Cbo: TComboBox; MinLarg: Integer = 115; MaxLarg: Integer = 320);
    procedure AplicarTemaEmDialogo(Dlg: TForm);
    procedure TratarExcecaoGlobal(Sender: TObject; E: Exception);

    procedure ConstruirMenusPopups;
    procedure ConstruirInterface;
    procedure ConstruirAbaOBM;
    procedure ConstruirAbaQuadroBranco;
    procedure AplicarEstiloQuadroBranco;
    procedure ReposicionarPainelZoomQB;
    procedure AtualizarTituloAbaQuadroBranco;
    procedure MarcarModificadoQuadroBranco(AModificado: Boolean);
    function QBConfirmarDescartarAlteracoes: Boolean;
    function QBNomeBaseSugerido: string;
    function QBSalvarEmCaminho(const Caminho: string): Boolean;
    function QBExecutarSalvar(ForcarComo: Boolean): Boolean;
    procedure PagesMainChange(Sender: TObject);
    procedure QBNovoClick(Sender: TObject);
    procedure QBAbrirClick(Sender: TObject);
    procedure QBSalvarClick(Sender: TObject);
    procedure QBSalvarComoClick(Sender: TObject);
    procedure QBExportarClick(Sender: TObject);
    procedure QBExportarPNGClick(Sender: TObject);
    procedure QBExportarJPGClick(Sender: TObject);
    procedure QBExportarPDFClick(Sender: TObject);
    procedure QBExportarSVGClick(Sender: TObject);
    procedure QBExecutarExportarRaster(ComoPNG: Boolean);
    procedure QBInserirImagemClick(Sender: TObject);
    procedure QBGirarEsqClick(Sender: TObject);
    procedure QBGirarDirClick(Sender: TObject);
    procedure QBEspelharHClick(Sender: TObject);
    procedure QBEspelharVClick(Sender: TObject);
    procedure QBOpacidadeBtnClick(Sender: TObject);
    procedure QBRecortarClick(Sender: TObject);
    procedure QBRestaurarCropClick(Sender: TObject);
    procedure QBCancelarCropClick(Sender: TObject);
    procedure QBCantosBtnClick(Sender: TObject);
    procedure QBCantosMenuItemClick(Sender: TObject);
    procedure QBBrilhoAjustarClick(Sender: TObject);
    procedure QBContrasteAjustarClick(Sender: TObject);
    procedure QBZerarAjustesClick(Sender: TObject);
    procedure AtualizarEstadoUIQuadroBranco;
    function QBCapturarSnapshot: string;
    procedure QBRegistrarUndo(const SnapAnterior: string);
    procedure QBExecutarUndo;
    procedure QBExecutarRedo;
    procedure QBCanvasAlterado(Sender: TObject);
    procedure QBCanvasSelecaoAlterada(Sender: TObject);
    procedure QBCanvasFerramentaAlterada(Sender: TObject);
    procedure QBCanvasZoomAlterado(Sender: TObject);
    procedure QBCanvasEditarTexto(Sender: TObject; El: TElementoQuadroLivre; Novo: Boolean);
    procedure QBCanvasHostResize(Sender: TObject);
    procedure QBFormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure QBFerramentaBtnClick(Sender: TObject);
    procedure QBBordaSwatchClick(Sender: TObject);
    procedure QBBordaCustomClick(Sender: TObject);
    procedure QBFundoSwatchClick(Sender: TObject);
    procedure QBFundoCustomClick(Sender: TObject);
    procedure QBEspessuraBtnClick(Sender: TObject);
    procedure QBConectorEstiloClick(Sender: TObject);
    procedure QBDesfazerClick(Sender: TObject);
    procedure QBRefazerClick(Sender: TObject);
    procedure QBTextoClick(Sender: TObject);
    procedure QBDuplicarClick(Sender: TObject);
    procedure QBFrenteClick(Sender: TObject);
    procedure QBTrasClick(Sender: TObject);
    procedure QBExcluirClick(Sender: TObject);
    procedure QBGradeClick(Sender: TObject);
    procedure QBSnapClick(Sender: TObject);
    procedure QBZoomOutClick(Sender: TObject);
    procedure QBZoomPctClick(Sender: TObject);
    procedure QBZoomInClick(Sender: TObject);
    procedure QBAjustarClick(Sender: TObject);
    function CriarGrupoRotuloControle(FlowPai: TWinControl; const TextoRotulo: string;
      Controle: TControl; out LblCriado: TLabel): TPanel;
    procedure ConfigurarColunasGrid;
    function CalcularLarguraMinimaColunaGrid(ColIdx: Integer): Integer;
    procedure GarantirLargurasMinimasGrid;
    procedure AjustarAlturasLinhasGrid;
    procedure AplicarLargurasColunasSalvas;
    procedure SalvarLargurasColunasAtuais;
    procedure AtualizarTituloJanela;
    procedure AtualizarResumoCasoBarra;
    procedure MarcarModificado(Valor: Boolean = True);
    function ConfirmarDescartarAlteracoes: Boolean;
    procedure AplicarTema;
    procedure AplicarTamanhoFonte;
    procedure AtualizarVisibilidadeCaderno;
    procedure AtualizarVisibilidadeAnalises;
    procedure AtualizarVisibilidadeBarraSimbolos;
    procedure AtualizarVisibilidadeMultiCasos;
    procedure ResetarEstadoTrocaDocumento;
    function NomeBaseArquivoSugerido: string;
    procedure AtualizarEstadoBotoesGrafo;
    procedure AtualizarFiltrosGrafoCombos;

    procedure CarregarCasosCombo;
    procedure SelecionarCasoAtual(Caso: TCaso);
    procedure AtualizarPickListsGrid;
    procedure AtualizarGrid;
    procedure AtualizarAnalises;
    procedure AtualizarCaderno;
    procedure AtualizarOBM;
    procedure AtualizarOBMQueixas;
    procedure AtualizarOBMPinpoints;
    procedure CarregarDetalhesPinpointSelecionado;
    procedure AtualizarEstadoBotoesPinpointDet;
    procedure AtualizarOBMComboTimeline;
    procedure AtualizarOBMTimeline;
    procedure AtualizarOBMIntervencoes;
    procedure AtualizarOBMOrganograma;
    procedure AtualizarEstadoBotoesOrganograma;
    procedure AtualizarOBMResumoBarra;
    function ObterQueixaOBMSelecionada: TQueixaOBM;
    function ObterPinpointOBMSelecionado: TPinpoint;
    function ObterEtapaTimelineSelecionada: TEtapaTimelineOBM;
    function ObterIntervencaoOBMSelecionada: TIntervencaoOBM;
    function SalvarDetalhesPinpointSeNecessario: Boolean;
    procedure AtualizarTudo;

    function ObterLinhaSelecionadaGrid: TLinha;
    function ObterLinhaDiagrama: TLinha;
    procedure SincronizarSelecaoLinha(L: TLinha);

    // Eventos de janela, teclado e menus
    procedure FormShowHandler(Sender: TObject);
    procedure FormResizeHandler(Sender: TObject);
    procedure FormWindowStateChangeHandler(Sender: TObject);
    procedure FormCloseQueryHandler(Sender: TObject; var CanClose: Boolean);
    procedure FormKeyDownHandler(Sender: TObject; var Key: Word; Shift: TShiftState);

    procedure BtnMenuPopupClick(Sender: TObject);
    procedure BtnJanelaMinClick(Sender: TObject);
    procedure BtnJanelaTelaCheiaClick(Sender: TObject);
    procedure BtnJanelaFecharClick(Sender: TObject);

    procedure MenuNovoArquivoClick(Sender: TObject);
    procedure MenuSalvarComoClick(Sender: TObject);
    procedure MenuSairClick(Sender: TObject);
    procedure MenuToggleTelaCheiaClick(Sender: TObject);
    procedure MenuToggleCadernoClick(Sender: TObject);
    procedure MenuToggleAnalisesClick(Sender: TObject);
    procedure MenuToggleSimbolosClick(Sender: TObject);
    procedure MenuFonteItemClick(Sender: TObject);
    procedure MenuComoUsarClick(Sender: TObject);
    procedure MenuAbrirExemploClick(Sender: TObject);
    procedure MenuSimbolosClick(Sender: TObject);
    procedure MenuAtalhosClick(Sender: TObject);
    procedure MenuSobreClick(Sender: TObject);
    procedure MenuVerificarAtualizacoesClick(Sender: TObject);
    procedure AoConcluirVerificacaoAtualizacao(const Res: TResultadoAtualizacao);
    procedure ExibirDialogoNovaAtualizacao(const Res: TResultadoAtualizacao);
    procedure MenuFormatoClick(Sender: TObject);
    procedure AbrirDialogoAjuda(SecaoInicial: Integer);

    procedure CboCasosChange(Sender: TObject);
    procedure BtnNovoCasoClick(Sender: TObject);
    procedure BtnEditarCasoClick(Sender: TObject);
    procedure BtnMesclarClick(Sender: TObject);
    procedure BtnComportamentosClick(Sender: TObject);
    procedure BtnAbrirClick(Sender: TObject);
    procedure BtnSalvarClick(Sender: TObject);
    procedure BtnSenhaClick(Sender: TObject);
    procedure BtnTemaClick(Sender: TObject);

    // Exportações
    procedure BtnExpCSVClick(Sender: TObject);
    procedure BtnExpSVGClick(Sender: TObject);
    procedure BtnExpImgClick(Sender: TObject);
    procedure BtnExpPDFClick(Sender: TObject);
    procedure BtnExpMDClick(Sender: TObject);
    procedure BtnExpDOCXClick(Sender: TObject);
    function AbrirDialogoExportarImagemSimples(const Titulo, SufixoArq: string;
      out EhPNG: Boolean; out Escala: Integer; out TemaEscuro: Boolean; out Caminho: string): Boolean;
    procedure BtnExpOrgSVGClick(Sender: TObject);
    procedure BtnExpOrgImgClick(Sender: TObject);

    // Símbolos
    procedure SimboloGlobalClick(Sender: TObject);
    procedure SimboloCadernoClick(Sender: TObject);

    // Tabela
    procedure BtnAddLinhaClick(Sender: TObject);
    procedure BtnDelLinhaClick(Sender: TObject);
    procedure BtnEditLinhaClick(Sender: TObject);
    procedure BtnHistLinhaClick(Sender: TObject);
    procedure BtnVerNoGrafoClick(Sender: TObject);
    procedure EdtFiltroTextoChange(Sender: TObject);
    procedure GridSelection(Sender: TObject; aCol, aRow: Integer);
    procedure GridValidateEntry(Sender: TObject; aCol, aRow: Integer;
      const OldValue: string; var NewValue: string);
    procedure GridDblClick(Sender: TObject);
    procedure GridMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure GridHeaderSized(Sender: TObject; IsColumn: Boolean; Index: Integer);
    procedure GridGetCellHint(Sender: TObject; ACol, ARow: Integer; var HintText: string);
    procedure GridDrawCell(Sender: TObject; aCol, aRow: Integer; aRect: TRect; aState: TGridDrawState);

    // Diagrama
    procedure BtnDiagAntClick(Sender: TObject);
    procedure BtnDiagProxClick(Sender: TObject);
    procedure PaintDiagrama(Sender: TObject);

    // Grafo e Análises
    procedure SplitAnalisesMoved(Sender: TObject);
    procedure BtnAtualizarAnalisesClick(Sender: TObject);
    procedure BtnAddLinhaGrafoClick(Sender: TObject);
    procedure BtnModoGrafoClick(Sender: TObject);
    procedure BtnReunirLinhaClick(Sender: TObject);
    procedure BtnRoteamentoGrafoClick(Sender: TObject);
    procedure BtnTrajetoAutoGrafoClick(Sender: TObject);
    procedure BtnOrganizarAutoClick(Sender: TObject);
    procedure MnuOrgEmCamadasClick(Sender: TObject);
    procedure MnuOrgLinhaRetaClick(Sender: TObject);
    procedure MnuOrgManterLivreClick(Sender: TObject);
    procedure BtnAjustarTelaClick(Sender: TObject);
    procedure BtnZoomInClick(Sender: TObject);
    procedure BtnZoomOutClick(Sender: TObject);
    procedure ChkSnapGradeChange(Sender: TObject);
    procedure ChkMinimapaChange(Sender: TObject);
    procedure BtnDesfazerClick(Sender: TObject);
    procedure BtnRefazerClick(Sender: TObject);
    procedure CboFiltroCompGrafoChange(Sender: TObject);
    procedure CboFiltroFaseGrafoChange(Sender: TObject);
    procedure EdtFiltroGrafoChange(Sender: TObject);
    procedure GrafoSelecionarNo(Sender: TObject; Linha: TLinha);
    procedure GrafoEditarNo(Sender: TObject; Linha: TLinha);
    procedure GrafoDuplicarNo(Sender: TObject; Linha: TLinha);
    procedure GrafoCriarNo(Sender: TObject; WorldX, WorldY: Double);
    procedure GrafoExcluirNo(Sender: TObject; Linha: TLinha);
    procedure GrafoAlterado(Sender: TObject);
    procedure GrafoEstruturaAlterada(Sender: TObject);
    procedure GrafoAviso(Sender: TObject; const Mensagem: string; EhCiclo: Boolean);
    procedure GrafoEditarSeta(Sender: TObject; const OrigemId, DestinoId: string; Ligacao: TLigacaoVisual);

    // Caderno de Hipóteses
    procedure SplitDireitoMoved(Sender: TObject);
    procedure LstCadernoSelectionChange(Sender: TObject; User: Boolean);
    procedure LstCadernoDrawItem(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
    procedure MemoNotaChange(Sender: TObject);
    procedure BtnNovaNotaClick(Sender: TObject);
    procedure BtnSalvarNotaClick(Sender: TObject);
    procedure BtnExcluirNotaClick(Sender: TObject);

    // Pinpoints & OBM
    procedure PagesOBMChange(Sender: TObject);
    procedure AjustarLayoutGridOBM(G: TStringGrid; const LargurasBase: array of Integer;
      ExpandirParaLargura: Boolean = True);
    procedure AjustarAlturasLinhasGridOBM(G: TStringGrid);
    procedure AjustarTodosGridsOBM;
    procedure OBMGridResize(Sender: TObject);
    procedure OBMGridHeaderSized(Sender: TObject; IsColumn: Boolean; Index: Integer);
    procedure OBMGridDrawCell(Sender: TObject; aCol, aRow: Integer; aRect: TRect; aState: TGridDrawState);
    procedure OBMGridGetCellHint(Sender: TObject; ACol, ARow: Integer; var HintText: string);
    procedure BtnOBMAddQueixaClick(Sender: TObject);
    procedure BtnOBMEditQueixaClick(Sender: TObject);
    procedure BtnOBMDelQueixaClick(Sender: TObject);
    procedure GridOBMQueixasDblClick(Sender: TObject);
    procedure BtnOBMAddPinpointClick(Sender: TObject);
    procedure BtnOBMEditPinpointClick(Sender: TObject);
    procedure BtnOBMDupPinpointClick(Sender: TObject);
    procedure BtnOBMDelPinpointClick(Sender: TObject);
    procedure GridOBMPinpointsSelection(Sender: TObject; aCol, aRow: Integer);
    procedure GridOBMPinpointsDblClick(Sender: TObject);
    procedure PinpointDetalheAlterado(Sender: TObject);
    procedure BtnOBMSalvarPinDetClick(Sender: TObject);
    procedure BtnOBMReverterPinDetClick(Sender: TObject);
    procedure CboOBMPinpointTimelineChange(Sender: TObject);
    procedure BtnOBMAddEtapaClick(Sender: TObject);
    procedure BtnOBMEditEtapaClick(Sender: TObject);
    procedure BtnOBMDelEtapaClick(Sender: TObject);
    procedure BtnOBMEtapaSubirClick(Sender: TObject);
    procedure BtnOBMEtapaDescerClick(Sender: TObject);
    procedure BtnOBMModeloTimelineClick(Sender: TObject);
    procedure GridOBMTimelineDblClick(Sender: TObject);
    procedure BtnOBMAddIntervClick(Sender: TObject);
    procedure BtnOBMEditIntervClick(Sender: TObject);
    procedure BtnOBMDelIntervClick(Sender: TObject);
    procedure GridOBMIntervencoesDblClick(Sender: TObject);
    function AbrirDialogoQueixaOBM(Q: TQueixaOBM; Novo: Boolean): Boolean;
    function AbrirDialogoEtapaTimelineOBM(E: TEtapaTimelineOBM; Novo: Boolean): Boolean;
    function AbrirDialogoIntervencaoOBM(Interv: TIntervencaoOBM; Novo: Boolean): Boolean;
    procedure BtnOBMOrgAddNoClick(Sender: TObject);
    procedure BtnOBMOrgConectarClick(Sender: TObject);
    procedure BtnOBMOrgEditarClick(Sender: TObject);
    procedure BtnOBMOrgRemoverClick(Sender: TObject);
    procedure BtnOBMOrgOrganizarClick(Sender: TObject);
    procedure BtnOBMOrgZoomOutClick(Sender: TObject);
    procedure BtnOBMOrgZoomInClick(Sender: TObject);
    procedure BtnOBMOrgAjustarClick(Sender: TObject);
    procedure BtnOBMOrgGradeClick(Sender: TObject);
    function OrganogramaCapturarSnapshot: string;
    procedure OrganogramaRegistrarUndo(const SnapAnterior: string);
    procedure OrganogramaAlterado(Sender: TObject);
    procedure OrganogramaSelecaoAlterada(Sender: TObject);
    procedure OrganogramaModoConectarAlterado(Sender: TObject);
    procedure OrganogramaEditarNo(Sender: TObject; No: TNoOrganograma);
    procedure OrganogramaEditarAresta(Sender: TObject; Aresta: TArestaOrganograma);
    procedure OrganogramaCriarNoEm(Sender: TObject; WorldX, WorldY: Double);
    procedure OrganogramaConectarNos(Sender: TObject; Origem, Destino: TNoOrganograma);
    procedure PaintOBMOrgLegendaPaint(Sender: TObject);
    function AbrirDialogoNoOrganograma(No: TNoOrganograma; Novo: Boolean): Boolean;
    function AbrirDialogoArestaOrganograma(Aresta: TArestaOrganograma; Novo: Boolean): Boolean;

    // Diálogos modais em código
    function ConfirmarNaTela(const Titulo, Mensagem, TextoConfirmar: string): Boolean;
    procedure AvisarNaTela(const Titulo, Mensagem: string);
    function AbrirDialogoCaso(var Codigo, Obs: string; const Titulo: string): Boolean;
    procedure AbrirDialogoComportamentos;
    function AbrirDialogoNovoComportamentoRapido(out NovoComp: TComportamento): Boolean;
    function AbrirDialogoEditarLinha(L: TLinha; FocarData: Boolean; out CriouCompExtra: Boolean): Boolean;
    function AbrirDialogoEditarLinha(L: TLinha; FocarData: Boolean = False): Boolean;
    procedure AbrirDialogoHistorico(L: TLinha);
    function PedirSenhaModal(const Titulo, Instrucao: string; Confirmar: Boolean; out SenhaOut: UTF8String): Boolean;
  public
    constructor Create(AOwner: TComponent); override;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
    destructor Destroy; override;
  end;

implementation

uses
  StrUtils;

const
  LARGURA_MIN_CONTEUDO = 900;
  ALTURA_MIN_CONTEUDO = 560;

  AVISO_OBM_DESCRITIVO =
    'OBM (OBSERVAR → INTERVIR → OBSERVAR): esta aba organiza dados observacionais e hipóteses de trabalho; ' +
    'não substitui avaliação técnica/clínica nem constitui prova experimental.';

  FUNCOES_PADRAO: array[0..5] of string = (
    'Sᴿ⁺', 'Sᴿ⁻', 'Sᴾ⁺', 'Sᴾ⁻', '∅', 'Automático/Sensorial'
  );
  SIMBOLOS_AC: array[0..13] of string = (
    '→', '←', '↔', '⇒', '↑', '↓', 'Sᴰ', 'S^Δ', 'Sᴿ⁺', 'Sᴿ⁻', 'Sᴾ⁺', 'Sᴾ⁻', '∅', 'Δ'
  );
  TIPOS_NOTA: array[0..3] of string = (
    'hipotese_funcional', 'ideia', 'hipotese_tratamento', 'pendencia'
  );
  STATUS_NOTA: array[0..3] of string = (
    'aberta', 'em_teste', 'confirmada', 'descartada'
  );
  TAMANHOS_FONTE_OPCOES: array[0..3] of Integer = (10, 11, 12, 13);

  COR_DESTAQUE_CLARO = $00D86F1D; // #1D6FD8
  COR_DESTAQUE_ESCURO = $00FFA34D; // #4DA3FF

function NomeFonteSistema: string;
begin
  {$IFDEF WINDOWS}
  Result := 'Segoe UI';
  {$ELSE}
  Result := 'Sans';
  {$ENDIF}
end;

function CriarBotaoPlano(
  ParentCtrl: TWinControl;
  const Legenda: string;
  ALeft, ATop, AWidth, AHeight: Integer;
  AOnClick: TNotifyEvent;
  ADestaque: Boolean = False
): TBotaoPlano;
begin
  Result := TBotaoPlano.Create(ParentCtrl);
  Result.Parent := ParentCtrl;
  Result.Caption := Legenda;
  Result.SetBounds(ALeft, ATop, AWidth, AHeight);
  Result.Destaque := ADestaque;
  Result.OnClick := AOnClick;
end;

function CriarBotaoFlow(
  FlowPai: TWinControl;
  const Legenda: string;
  AWidth, AHeight: Integer;
  AOnClick: TNotifyEvent;
  ADestaque: Boolean = False;
  MargemDir: Integer = 6
): TBotaoPlano;
begin
  Result := TBotaoPlano.Create(FlowPai);
  Result.Parent := FlowPai;
  Result.Caption := Legenda;
  Result.Width := AWidth;
  Result.Height := AHeight;
  Result.Destaque := ADestaque;
  Result.BorderSpacing.Right := MargemDir;
  Result.BorderSpacing.Top := 3;
  Result.BorderSpacing.Bottom := 3;
  Result.OnClick := AOnClick;
end;

function CriarBotaoModal(ParentCtrl: TWinControl; const Legenda: string;
  ALeft, ATop, AWidth, AHeight: Integer; AOnClick: TNotifyEvent): TButton;
begin
  Result := TButton.Create(ParentCtrl);
  Result.Parent := ParentCtrl;
  Result.Caption := Legenda;
  Result.SetBounds(ALeft, ATop, AWidth, AHeight);
  Result.OnClick := AOnClick;
end;

{ TBotaoPlano }

constructor TBotaoPlano.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Flat := True;
  FTemaEscuro := True;
  FDestaque := False;
  FAtivo := False;
  FSemBorda := False;
  FAlertaHover := False;
  Cursor := crHandPoint;
end;

procedure TBotaoPlano.SetTemaEscuro(AValue: Boolean);
begin
  if FTemaEscuro <> AValue then
  begin
    FTemaEscuro := AValue;
    Invalidate;
  end;
end;

procedure TBotaoPlano.SetDestaque(AValue: Boolean);
begin
  if FDestaque <> AValue then
  begin
    FDestaque := AValue;
    Invalidate;
  end;
end;

procedure TBotaoPlano.SetAtivo(AValue: Boolean);
begin
  if FAtivo <> AValue then
  begin
    FAtivo := AValue;
    Invalidate;
  end;
end;

procedure TBotaoPlano.SetSemBorda(AValue: Boolean);
begin
  if FSemBorda <> AValue then
  begin
    FSemBorda := AValue;
    Invalidate;
  end;
end;

procedure TBotaoPlano.Paint;
var
  CorBg, CorBorda, CorTxt, CorAcc: TColor;
  TW, TH: Integer;
begin
  if FTemaEscuro then CorAcc := COR_DESTAQUE_ESCURO else CorAcc := COR_DESTAQUE_CLARO;

  if not Enabled then
  begin
    if FTemaEscuro then
    begin
      CorBg := $00241F1B;
      CorBorda := $0038302A;
      CorTxt := $006E655D;
    end
    else
    begin
      CorBg := $00F2EFEA;
      CorBorda := $00DFD9D2;
      CorTxt := $00A59E96;
    end;
  end
  else if FAlertaHover and MouseInControl then
  begin
    CorBg := $00343AE0;
    CorBorda := CorBg;
    CorTxt := clWhite;
  end
  else if FDestaque or FAtivo then
  begin
    CorBg := CorAcc;
    if MouseInControl then
    begin
      if FTemaEscuro then CorBg := $00FFB46E else CorBg := $00C25D12;
    end;
    CorBorda := CorBg;
    CorTxt := CorTextoContraste(CorBg);
  end
  else if FSemBorda then
  begin
    if FTemaEscuro then
    begin
      if MouseInControl then CorBg := $003B322B else CorBg := $00231E1A;
      CorBorda := CorBg;
      CorTxt := $00F5F0EB;
    end
    else
    begin
      if MouseInControl then CorBg := $00EAE4DC else CorBg := $00F7F4F0;
      CorBorda := CorBg;
      CorTxt := $00241D17;
    end;
  end
  else
  begin
    if FTemaEscuro then
    begin
      if MouseInControl then CorBg := $003F362E else CorBg := $00312A24;
      CorBorda := $0050453B;
      CorTxt := $00F5F0EB;
    end
    else
    begin
      if MouseInControl then CorBg := $00F3EDE6 else CorBg := clWhite;
      CorBorda := $00D4C9BE;
      CorTxt := $00241D17;
    end;
  end;

  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := CorBg;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Pen.Color := CorBorda;
  if FSemBorda then
    Canvas.RoundRect(0, 0, Width, Height, 4, 4)
  else
    Canvas.RoundRect(0, 0, Width, Height, 6, 6);

  if Caption <> '' then
  begin
    Canvas.Brush.Style := bsClear;
    Canvas.Font.Assign(Font);
    Canvas.Font.Color := CorTxt;
    if FDestaque or FAtivo then
      Canvas.Font.Style := [fsBold]
    else
      Canvas.Font.Style := [];
    TW := LarguraTextoAC(Canvas, Caption);
    TH := Canvas.TextHeight('S');
    DesenharTextoAC(Canvas, Max(2, (Width - TW) div 2), Max(1, (Height - TH) div 2), Caption);
  end;
end;

{ TBotaoFerramentaQB }

constructor TBotaoFerramentaQB.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Flat := True;
  FTemaEscuro := True;
  FAtivo := False;
  FFerramenta := fqlSelecionar;
  FEhAcaoImagem := False;
  ShowHint := True;
  Cursor := crHandPoint;
end;

procedure TBotaoFerramentaQB.SetTemaEscuro(AValue: Boolean);
begin
  if FTemaEscuro <> AValue then
  begin
    FTemaEscuro := AValue;
    Invalidate;
  end;
end;

procedure TBotaoFerramentaQB.SetAtivo(AValue: Boolean);
begin
  if FAtivo <> AValue then
  begin
    FAtivo := AValue;
    Invalidate;
  end;
end;

procedure TBotaoFerramentaQB.Paint;
var
  CorBg, CorBorda, CorIco, CorAcc: TColor;
  CX, CY: Integer;
  Pts: array of TPoint;
begin
  if FTemaEscuro then CorAcc := COR_DESTAQUE_ESCURO else CorAcc := COR_DESTAQUE_CLARO;

  if FAtivo then
  begin
    CorBg := CorAcc;
    CorBorda := CorAcc;
    CorIco := CorTextoContraste(CorAcc);
  end
  else if FTemaEscuro then
  begin
    if MouseInControl then CorBg := $003C342D else CorBg := $002A2420;
    if MouseInControl then CorBorda := $005A4E43 else CorBorda := $0038312B;
    CorIco := $00F2ECE6;
  end
  else
  begin
    if MouseInControl then CorBg := $00EFE9E1 else CorBg := clWhite;
    if MouseInControl then CorBorda := $00C9BEB2 else CorBorda := $00DFD8CE;
    CorIco := $002A241E;
  end;

  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := CorBg;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Pen.Color := CorBorda;
  Canvas.RoundRect(1, 1, Width - 1, Height - 1, 8, 8);

  CX := Width div 2;
  CY := Height div 2;

  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Color := CorIco;
  Canvas.Pen.Width := 2;
  Canvas.Brush.Style := bsClear;

  if FEhAcaoImagem then
  begin
    Canvas.RoundRect(CX - 9, CY - 7, CX + 9, CY + 7, 3, 3);
    Canvas.Pen.Width := 1;
    Canvas.Ellipse(CX - 6, CY - 4, CX - 2, CY);
    SetLength(Pts, 5);
    Pts[0] := Point(CX - 8, CY + 6);
    Pts[1] := Point(CX - 3, CY + 1);
    Pts[2] := Point(CX, CY + 4);
    Pts[3] := Point(CX + 4, CY - 1);
    Pts[4] := Point(CX + 8, CY + 6);
    Canvas.Polyline(Pts);
    Exit;
  end;

  case FFerramenta of
    fqlSelecionar:
      begin
        SetLength(Pts, 6);
        Pts[0] := Point(CX - 5, CY - 8);
        Pts[1] := Point(CX - 5, CY + 6);
        Pts[2] := Point(CX - 1, CY + 2);
        Pts[3] := Point(CX + 2, CY + 8);
        Pts[4] := Point(CX + 5, CY + 6);
        Pts[5] := Point(CX + 1, CY + 1);
        Canvas.Brush.Style := bsSolid;
        Canvas.Brush.Color := CorIco;
        Canvas.Pen.Width := 1;
        Canvas.Polygon([
          Point(CX - 5, CY - 8),
          Point(CX - 5, CY + 7),
          Point(CX - 1, CY + 3),
          Point(CX + 5, CY + 3)
        ]);
        Canvas.Pen.Width := 2;
        Canvas.MoveTo(CX - 1, CY + 3);
        Canvas.LineTo(CX + 3, CY + 8);
      end;

    fqlPostIt:
      begin
        Canvas.Brush.Style := bsSolid;
        if FAtivo then
          Canvas.Brush.Color := CorBg
        else
          Canvas.Brush.Color := $009DF5FF; // #FFF59D em BGR
        Canvas.Pen.Width := 1;
        Canvas.Pen.Color := CorIco;
        Canvas.Rectangle(CX - 8, CY - 8, CX + 8, CY + 8);
        // Dobra no canto inferior direito
        Canvas.MoveTo(CX + 2, CY + 8);
        Canvas.LineTo(CX + 2, CY + 3);
        Canvas.LineTo(CX + 8, CY + 3);
      end;

    fqlRetangulo:
      begin
        Canvas.RoundRect(CX - 9, CY - 7, CX + 9, CY + 7, 4, 4);
      end;

    fqlElipse:
      begin
        Canvas.Ellipse(CX - 9, CY - 7, CX + 9, CY + 7);
      end;

    fqlTexto:
      begin
        Canvas.Font.Name := 'default';
        Canvas.Font.Style := [fsBold];
        Canvas.Font.Size := 13;
        Canvas.Font.Color := CorIco;
        Canvas.Brush.Style := bsClear;
        Canvas.TextOut(CX - Canvas.TextWidth('T') div 2, CY - Canvas.TextHeight('T') div 2, 'T');
      end;

    fqlSeta:
      begin
        Canvas.MoveTo(CX - 8, CY + 7);
        Canvas.LineTo(CX + 7, CY - 7);
        Canvas.MoveTo(CX + 7, CY - 7);
        Canvas.LineTo(CX + 1, CY - 7);
        Canvas.MoveTo(CX + 7, CY - 7);
        Canvas.LineTo(CX + 7, CY - 1);
      end;

    fqlTracoLivre:
      begin
        SetLength(Pts, 5);
        Pts[0] := Point(CX - 9, CY + 5);
        Pts[1] := Point(CX - 4, CY - 6);
        Pts[2] := Point(CX, CY + 2);
        Pts[3] := Point(CX + 4, CY - 4);
        Pts[4] := Point(CX + 9, CY + 4);
        Canvas.Polyline(Pts);
      end;

    fqlBorracha:
      begin
        Canvas.Pen.Width := 2;
        Canvas.RoundRect(CX - 8, CY - 5, CX + 8, CY + 6, 3, 3);
        Canvas.MoveTo(CX - 1, CY - 5);
        Canvas.LineTo(CX - 1, CY + 6);
        Canvas.MoveTo(CX - 6, CY + 8);
        Canvas.LineTo(CX + 8, CY + 8);
      end;
  end;
end;

{ TBotaoCorSwatchQB }

constructor TBotaoCorSwatchQB.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Flat := True;
  FCorHex := '';
  FEhFundo := False;
  FSelecionado := False;
  FTemaEscuro := True;
  ShowHint := True;
  Cursor := crHandPoint;
end;

procedure TBotaoCorSwatchQB.SetCorHex(const AValue: string);
begin
  FCorHex := NormalizarHexCorQL(AValue);
  Invalidate;
end;

procedure TBotaoCorSwatchQB.SetSelecionado(AValue: Boolean);
begin
  if FSelecionado <> AValue then
  begin
    FSelecionado := AValue;
    Invalidate;
  end;
end;

procedure TBotaoCorSwatchQB.SetTemaEscuro(AValue: Boolean);
begin
  if FTemaEscuro <> AValue then
  begin
    FTemaEscuro := AValue;
    Invalidate;
  end;
end;

procedure TBotaoCorSwatchQB.Paint;
var
  CorAcc, CorPreench, CorBorda: TColor;
begin
  if FTemaEscuro then CorAcc := COR_DESTAQUE_ESCURO else CorAcc := COR_DESTAQUE_CLARO;

  if FSelecionado then
  begin
    Canvas.Brush.Style := bsClear;
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 2;
    Canvas.Pen.Color := CorAcc;
    Canvas.RoundRect(1, 1, Width - 1, Height - 1, 5, 5);
  end;

  if FCorHex = '' then
  begin
    if FTemaEscuro then
    begin
      CorPreench := $002E2924;
      CorBorda := $006A6056;
    end
    else
    begin
      CorPreench := clWhite;
      CorBorda := $00B8AFA6;
    end;
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := CorPreench;
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 1;
    Canvas.Pen.Color := CorBorda;
    Canvas.RoundRect(4, 4, Width - 4, Height - 4, 4, 4);
    if FEhFundo then
    begin
      // Diagonal vermelha indicando sem fundo / transparente
      Canvas.Pen.Color := $004444DF;
      Canvas.Pen.Width := 1;
      Canvas.MoveTo(6, Height - 6);
      Canvas.LineTo(Width - 6, 6);
    end
    else
    begin
      // Círculo indicando cor padrão do tema
      Canvas.Brush.Color := IfThen(FTemaEscuro, $00EAE4DC, $002A241E);
      Canvas.Pen.Color := Canvas.Brush.Color;
      Canvas.Ellipse(7, 7, Width - 7, Height - 7);
    end;
  end
  else
  begin
    CorPreench := HexParaCor(FCorHex, clWhite);
    if FTemaEscuro then CorBorda := $00665D54 else CorBorda := $00ACA39A;
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := CorPreench;
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 1;
    Canvas.Pen.Color := CorBorda;
    Canvas.RoundRect(4, 4, Width - 4, Height - 4, 4, 4);
  end;
end;

{ Helper para barra de símbolos e criação rápida de comportamento dentro do diálogo Editar Linha }
type
  TDlgEditarLinhaHelper = class
  public
    FormPai: TFormPrincipal;
    Dlg: TForm;
    CboCompRef: TComboBox;
    UltimoCompIdx: Integer;
    CriouComportamento: Boolean;
    AlvoPadrao: TCustomEdit;
    UltimoEditFocado: TCustomEdit;
    procedure PopularComboComportamentos(const SelecionarCompId: string);
    procedure CboCompChange(Sender: TObject);
    procedure ControlEnter(Sender: TObject);
    procedure SimboloDlgClick(Sender: TObject);
  end;

  TNovoCompRapidoHelper = class
  public
    ShpPreview: TShape;
    CorEscolhida: TColor;
    procedure BtnEscolherCorClick(Sender: TObject);
    procedure SwatchPaletaMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
  end;

procedure TNovoCompRapidoHelper.BtnEscolherCorClick(Sender: TObject);
var
  CD: TColorDialog;
begin
  CD := TColorDialog.Create(nil);
  try
    CD.Color := CorEscolhida;
    if CD.Execute then
    begin
      CorEscolhida := CD.Color;
      if ShpPreview <> nil then
        ShpPreview.Brush.Color := CorEscolhida;
    end;
  finally
    CD.Free;
  end;
end;

procedure TNovoCompRapidoHelper.SwatchPaletaMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if (Button = mbLeft) and (Sender is TShape) then
  begin
    CorEscolhida := TShape(Sender).Brush.Color;
    if ShpPreview <> nil then
      ShpPreview.Brush.Color := CorEscolhida;
  end;
end;

procedure TDlgEditarLinhaHelper.PopularComboComportamentos(const SelecionarCompId: string);
var
  I, IdxSel: Integer;
  Caso: TCaso;
begin
  if (CboCompRef = nil) or (FormPai = nil) then Exit;
  Caso := FormPai.FCasoAtual;
  CboCompRef.Items.BeginUpdate;
  try
    CboCompRef.Items.Clear;
    CboCompRef.Items.AddObject('(Nenhum)', nil);
    IdxSel := 0;
    if Caso <> nil then
    begin
      for I := 0 to Caso.Comportamentos.Count - 1 do
      begin
        CboCompRef.Items.AddObject(Caso.Comportamentos[I].Nome, Caso.Comportamentos[I]);
        if Caso.Comportamentos[I].Id = SelecionarCompId then
          IdxSel := I + 1;
      end;
    end;
    CboCompRef.Items.AddObject('+ Novo comportamento…', TObject(PtrInt(-1)));
    CboCompRef.ItemIndex := IdxSel;
    UltimoCompIdx := IdxSel;
  finally
    CboCompRef.Items.EndUpdate;
  end;
end;

procedure TDlgEditarLinhaHelper.CboCompChange(Sender: TObject);
var
  NovoComp: TComportamento;
begin
  if (CboCompRef = nil) or (FormPai = nil) then Exit;
  if (CboCompRef.ItemIndex >= 0) and
     (PtrInt(CboCompRef.Items.Objects[CboCompRef.ItemIndex]) = -1) then
  begin
    if FormPai.AbrirDialogoNovoComportamentoRapido(NovoComp) and (NovoComp <> nil) then
    begin
      CriouComportamento := True;
      PopularComboComportamentos(NovoComp.Id);
    end
    else
      CboCompRef.ItemIndex := EnsureRange(UltimoCompIdx, 0, Max(0, CboCompRef.Items.Count - 2));
  end
  else if CboCompRef.ItemIndex >= 0 then
    UltimoCompIdx := CboCompRef.ItemIndex;
end;

procedure TDlgEditarLinhaHelper.ControlEnter(Sender: TObject);
begin
  if Sender is TCustomEdit then
    UltimoEditFocado := TCustomEdit(Sender);
end;

procedure TDlgEditarLinhaHelper.SimboloDlgClick(Sender: TObject);
var
  Simb: string;
  Alvo: TCustomEdit;
begin
  if not (Sender is TSpeedButton) then Exit;
  Simb := TSpeedButton(Sender).Caption;
  Alvo := nil;
  if (Dlg <> nil) and (Dlg.ActiveControl is TCustomEdit) then
    Alvo := TCustomEdit(Dlg.ActiveControl)
  else if UltimoEditFocado <> nil then
    Alvo := UltimoEditFocado
  else
    Alvo := AlvoPadrao;

  if Alvo <> nil then
  begin
    Alvo.SelText := Simb;
    if Alvo.CanFocus then Alvo.SetFocus;
  end;
end;

{ TFormPrincipal }

constructor TFormPrincipal.Create(AOwner: TComponent);
begin
  CreateNew(AOwner, 0);
end;

constructor TFormPrincipal.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);

  // Fundo escuro imediato antes de mapear a janela para evitar qualquer flash branco
  Color := $001E1916;
  BorderStyle := bsSizeable;
  BorderIcons := [biSystemMenu, biMinimize, biMaximize];
  Constraints.MinWidth := 420;
  Constraints.MinHeight := 300;
  KeyPreview := True;

  Font.Name := NomeFonteSistema;
  Font.Size := 10;

  OnShow := @FormShowHandler;
  OnResize := @FormResizeHandler;
  OnWindowStateChange := @FormWindowStateChangeHandler;
  OnCloseQuery := @FormCloseQueryHandler;
  OnKeyDown := @FormKeyDownHandler;
  Application.OnException := @TratarExcecaoGlobal;

  CriptoInicializar;

  FDoc := CriarDocumentoInicial;
  // Carrega preferências locais salvas (tema, tamanho/posição da janela, painéis, fonte)
  CarregarPreferenciasLocais(FDoc.Configuracoes);

  FCaminhoArquivo := '';
  FSenhaAtual := '';
  FModificado := False;
  FEmTelaCheia := False;
  FJanelaPronta := False;

  CarregarIconeAplicativo;
  ConfigurarGeometriaInicialJanela;
  ConstruirMenusPopups;
  ConstruirInterface;

  // Aplica tema escuro/claro, fonte e visibilidade ANTES de exibir a janela
  AplicarTamanhoFonte;
  AtualizarVisibilidadeBarraSimbolos;
  AtualizarVisibilidadeCaderno;
  AtualizarVisibilidadeAnalises;
  AplicarTema;

  CarregarCasosCombo;
  if FDoc.Casos.Count > 0 then
    SelecionarCasoAtual(FDoc.Casos[0]);
  AtualizarVisibilidadeMultiCasos;
  AtualizarTituloJanela;

  FStatusBar.SimpleText := 'Pronto.';
end;

destructor TFormPrincipal.Destroy;
begin
  if FThreadAtualizacao <> nil then
  begin
    FThreadAtualizacao.DesvincularCallback;
    FThreadAtualizacao := nil;
  end;
  if Application <> nil then
    Application.OnException := nil;
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.Caso := nil;
  FreeAndNil(FCasoQuadroBrancoIndep);
  FreeAndNil(FUndoQuadroBranco);
  FreeAndNil(FRedoQuadroBranco);
  FreeAndNil(FDoc);
  inherited Destroy;
end;

procedure TFormPrincipal.CarregarIconeAplicativo;
var
  Res: TLResource;
  PNG: TPortableNetworkGraphic;
  MS: TMemoryStream;
  UsarPNG: Boolean;
begin
  // Limpa qualquer ícone residual do formulário antes de definir o ícone oficial
  Icon.Clear;

  {$IFDEF WINDOWS}
  // No Windows, MAINICON do BFA.res (compilado a partir do BFA.ico BMP 32-bit 16..256 px) popula Application.Icon
  UsarPNG := (Application.Icon = nil) or Application.Icon.Empty;
  if not UsarPNG then
    Icon.Assign(Application.Icon);
  {$ELSE}
  // No Linux (GTK2), carregar MAINICON de recurso .ico passa por GDIPixmap + máscara 1-bit (ApplyMask),
  // o que pode deixar o ícone cinza/transparente na barra de título e Alt+Tab.
  // Definindo Application.Icon e Form.Icon via TPortableNetworkGraphic RGBA 32-bit, o LCL-GTK2 usa GdkPixbuf direto e colorido.
  UsarPNG := True;
  {$ENDIF}

  if UsarPNG then
  begin
    Res := LazarusResources.Find('BFA_ICON_256');
    if Res = nil then
      Res := LazarusResources.Find('BFA_ICON_64');
    if Res <> nil then
    begin
      PNG := TPortableNetworkGraphic.Create;
      MS := TMemoryStream.Create;
      try
        if Length(Res.Value) > 0 then
        begin
          MS.WriteBuffer(Res.Value[1], Length(Res.Value));
          MS.Position := 0;
          PNG.LoadFromStream(MS);
          Application.Icon.Assign(PNG);
          Icon.Assign(PNG);
        end;
      finally
        MS.Free;
        PNG.Free;
      end;
    end;
  end;
end;

function TFormPrincipal.ExtrairParametroTamanhoCLI(out LargCLI, AltCLI: Integer): Boolean;
const
  PREFIXO = '--tamanho=';
var
  I, PosX: Integer;
  Arg, Val, SLarg, SAlt: string;
begin
  Result := False;
  LargCLI := 0;
  AltCLI := 0;
  for I := 1 to ParamCount do
  begin
    Arg := Trim(ParamStr(I));
    if AnsiStartsText(PREFIXO, Arg) then
    begin
      Val := LowerCase(Copy(Arg, Length(PREFIXO) + 1, MaxInt));
      Val := StringReplace(Val, '×', 'x', [rfReplaceAll]);
      PosX := Pos('x', Val);
      if PosX > 1 then
      begin
        SLarg := Copy(Val, 1, PosX - 1);
        SAlt := Copy(Val, PosX + 1, MaxInt);
        LargCLI := StrToIntDef(SLarg, 0);
        AltCLI := StrToIntDef(SAlt, 0);
        if (LargCLI >= 360) and (AltCLI >= 260) then
          Exit(True);
      end;
    end;
  end;
end;

procedure TFormPrincipal.ConfigurarGeometriaInicialJanela;
var
  Mon, MonValido: TMonitor;
  WA, RSalvo, RInter: TRect;
  WorkW, WorkH, W, H, L, T, I, LargCLI, AltCLI: Integer;
begin
  Position := poDesigned;
  WindowState := wsNormal;
  FEstadoPendenteShow := 'normal';
  FTamanhoCLIAtivo := False;

  Mon := Screen.MonitorFromPoint(Mouse.CursorPos);
  if Mon = nil then
    Mon := Screen.PrimaryMonitor;

  if Mon <> nil then
    WA := Mon.WorkareaRect
  else
    WA := Rect(0, 0, Screen.Width, Screen.Height);

  WorkW := Max(640, WA.Right - WA.Left);
  WorkH := Max(480, WA.Bottom - WA.Top);

  // 1) Parâmetro de linha de comando --tamanho=LxA para testar resoluções
  if ExtrairParametroTamanhoCLI(LargCLI, AltCLI) then
  begin
    FTamanhoCLIAtivo := True;
    W := Min(LargCLI, WorkW);
    H := Min(AltCLI, WorkH);
    L := WA.Left + Max(0, (WorkW - W) div 2);
    T := WA.Top + Max(0, (WorkH - H) div 2);
    SetBounds(L, T, W, H);
    FBoundsNormais := BoundsRect;
    Exit;
  end;

  // 2) Se há geometria salva, valida contra todos os monitores ativos
  if FDoc.Configuracoes.JanelaSalva and
     (FDoc.Configuracoes.JanelaLargura >= 420) and
     (FDoc.Configuracoes.JanelaAltura >= 300) then
  begin
    RSalvo := Rect(
      FDoc.Configuracoes.JanelaX,
      FDoc.Configuracoes.JanelaY,
      FDoc.Configuracoes.JanelaX + FDoc.Configuracoes.JanelaLargura,
      FDoc.Configuracoes.JanelaY + FDoc.Configuracoes.JanelaAltura
    );

    MonValido := nil;
    for I := 0 to Screen.MonitorCount - 1 do
    begin
      RInter := Rect(0, 0, 0, 0);
      if IntersectRect(RInter, RSalvo, Screen.Monitors[I].WorkareaRect) then
      begin
        if ((RInter.Right - RInter.Left) >= 140) and ((RInter.Bottom - RInter.Top) >= 90) then
        begin
          MonValido := Screen.Monitors[I];
          Break;
        end;
      end;
    end;

    if MonValido <> nil then
    begin
      WA := MonValido.WorkareaRect;
      WorkW := Max(640, WA.Right - WA.Left);
      WorkH := Max(480, WA.Bottom - WA.Top);
      W := Min(FDoc.Configuracoes.JanelaLargura, WorkW);
      H := Min(FDoc.Configuracoes.JanelaAltura, WorkH);
      L := EnsureRange(FDoc.Configuracoes.JanelaX, WA.Left, Max(WA.Left, WA.Right - W));
      T := EnsureRange(FDoc.Configuracoes.JanelaY, WA.Top, Max(WA.Top, WA.Bottom - H));
      SetBounds(L, T, W, H);
      FBoundsNormais := BoundsRect;
      // Nunca iniciar em tela cheia sem controle; restaura maximizada ou tela cheia se salva
      FEstadoPendenteShow := FDoc.Configuracoes.JanelaEstado;
      if FEstadoPendenteShow = 'tela_cheia' then
        FEstadoPendenteShow := 'normal'; // Regra explícita: "Nunca iniciar em tela cheia."
      Exit;
    end;
  end;

  // 3) Tamanho inicial padrão (ou monitor ausente): ~85% da área útil, centralizada, nunca maior que área útil
  W := Min(WorkW, Round(WorkW * 0.85));
  H := Min(WorkH, Round(WorkH * 0.85));
  L := WA.Left + (WorkW - W) div 2;
  T := WA.Top + (WorkH - H) div 2;
  SetBounds(L, T, W, H);
  FBoundsNormais := BoundsRect;
end;

procedure TFormPrincipal.CapturarGeometriaJanelaParaConfig;
begin
  if (FDoc = nil) or FTamanhoCLIAtivo then Exit;

  if (not FEmTelaCheia) and (WindowState = wsNormal) and (Width >= 420) and (Height >= 300) then
    FBoundsNormais := BoundsRect;

  if (FBoundsNormais.Right - FBoundsNormais.Left >= 420) and
     (FBoundsNormais.Bottom - FBoundsNormais.Top >= 300) then
  begin
    FDoc.Configuracoes.JanelaSalva := True;
    FDoc.Configuracoes.JanelaX := FBoundsNormais.Left;
    FDoc.Configuracoes.JanelaY := FBoundsNormais.Top;
    FDoc.Configuracoes.JanelaLargura := FBoundsNormais.Right - FBoundsNormais.Left;
    FDoc.Configuracoes.JanelaAltura := FBoundsNormais.Bottom - FBoundsNormais.Top;
  end;

  if FEmTelaCheia then
    FDoc.Configuracoes.JanelaEstado := 'tela_cheia'
  else if WindowState = wsMaximized then
    FDoc.Configuracoes.JanelaEstado := 'maximizada'
  else
    FDoc.Configuracoes.JanelaEstado := 'normal';
end;

procedure TFormPrincipal.DefinirTelaCheia(Ativar: Boolean);
{$IFDEF WINDOWS}
var
  Mon: TMonitor;
{$ENDIF}
begin
  if FEmTelaCheia = Ativar then Exit;

  if Ativar then
  begin
    FEstadoAntesTelaCheia := WindowState;
    if WindowState = wsNormal then
      FBoundsAntesTelaCheia := BoundsRect
    else
      FBoundsAntesTelaCheia := FBoundsNormais;

    FEmTelaCheia := True;
    {$IFDEF WINDOWS}
    Mon := Screen.MonitorFromWindow(Handle);
    if Mon = nil then Mon := Screen.PrimaryMonitor;
    WindowState := wsNormal;
    BorderStyle := bsNone;
    if Mon <> nil then
      BoundsRect := Mon.BoundsRect;
    {$ELSE}
    WindowState := wsFullScreen;
    {$ENDIF}
  end
  else
  begin
    FEmTelaCheia := False;
    {$IFDEF WINDOWS}
    BorderStyle := bsSizeable;
    if (FBoundsAntesTelaCheia.Right > FBoundsAntesTelaCheia.Left) then
      BoundsRect := FBoundsAntesTelaCheia;
    if FEstadoAntesTelaCheia = wsMaximized then
      WindowState := wsMaximized
    else
      WindowState := wsNormal;
    {$ELSE}
    if FEstadoAntesTelaCheia = wsMaximized then
      WindowState := wsMaximized
    else
    begin
      WindowState := wsNormal;
      if (FBoundsAntesTelaCheia.Right > FBoundsAntesTelaCheia.Left) then
        BoundsRect := FBoundsAntesTelaCheia;
    end;
    {$ENDIF}
  end;

  if FMnuExibirTelaCheia <> nil then
    FMnuExibirTelaCheia.Checked := FEmTelaCheia;
  // Faixa de controles do app visível SOMENTE em tela cheia para não duplicar a barra de título nativa
  if FPnlControlesJanela <> nil then
    FPnlControlesJanela.Visible := FEmTelaCheia;
  if FBtnJanelaTelaCheia <> nil then
  begin
    FBtnJanelaTelaCheia.Ativo := FEmTelaCheia;
    if FEmTelaCheia then
      FBtnJanelaTelaCheia.Hint := 'Sair da tela cheia (F11 ou Esc)'
    else
      FBtnJanelaTelaCheia.Hint := 'Alternar tela cheia (F11)';
  end;
end;

procedure TFormPrincipal.AlternarTelaCheia;
begin
  DefinirTelaCheia(not FEmTelaCheia);
end;

procedure TFormPrincipal.TratarExcecaoGlobal(Sender: TObject; E: Exception);
var
  Msg: string;
begin
  if E <> nil then
    Msg := E.Message
  else
    Msg := 'Erro desconhecido.';

  MessageDlg(
    'Atenção — BFA',
    'Não foi possível concluir a última ação:' + LineEnding + LineEnding +
    Msg + LineEnding + LineEnding +
    'Seus dados em memória permanecem preservados.',
    mtWarning, [mbOK], 0
  );
end;

procedure TFormPrincipal.ConstruirMenusPopups;

  function NovoItem(Pop: TPopupMenu; Pai: TMenuItem; const Titulo: string;
    AOnClick: TNotifyEvent; Atalho: TShortCut = 0): TMenuItem;
  begin
    Result := TMenuItem.Create(Self);
    Result.Caption := Titulo;
    Result.OnClick := AOnClick;
    if Atalho <> 0 then
      Result.ShortCut := Atalho;
    if Pai <> nil then
      Pai.Add(Result)
    else
      Pop.Items.Add(Result);
  end;

  procedure NovoSeparador(Pop: TPopupMenu);
  var
    Sep: TMenuItem;
  begin
    Sep := TMenuItem.Create(Self);
    Sep.Caption := '-';
    Pop.Items.Add(Sep);
  end;

var
  I: Integer;
begin
  // 1. Arquivo
  FPopArquivo := TPopupMenu.Create(Self);
  FMnuArqNovo := NovoItem(FPopArquivo, nil, '&Novo', @MenuNovoArquivoClick, ShortCut(VK_N, [ssCtrl]));
  FMnuArqAbrir := NovoItem(FPopArquivo, nil, '&Abrir...', @BtnAbrirClick, ShortCut(VK_O, [ssCtrl]));
  FMnuArqSalvar := NovoItem(FPopArquivo, nil, '&Salvar', @BtnSalvarClick, ShortCut(VK_S, [ssCtrl]));
  FMnuArqSalvarComo := NovoItem(FPopArquivo, nil, 'Salvar &como...', @MenuSalvarComoClick, ShortCut(VK_S, [ssCtrl, ssShift]));
  NovoSeparador(FPopArquivo);
  FMnuArqMesclar := NovoItem(FPopArquivo, nil, '&Mesclar arquivo...', @BtnMesclarClick);
  FMnuArqSenha := NovoItem(FPopArquivo, nil, '&Proteger com senha...', @BtnSenhaClick);
  NovoSeparador(FPopArquivo);
  FMnuArqSair := NovoItem(FPopArquivo, nil, 'Sai&r', @MenuSairClick);

  // 2. Caso
  FPopCaso := TPopupMenu.Create(Self);
  FMnuCasoNovo := NovoItem(FPopCaso, nil, '&Novo caso', @BtnNovoCasoClick);
  FMnuCasoEditar := NovoItem(FPopCaso, nil, '&Editar caso...', @BtnEditarCasoClick);
  FMnuCasoComps := NovoItem(FPopCaso, nil, '&Comportamentos...', @BtnComportamentosClick);

  // 3. Exportar
  FPopExportar := TPopupMenu.Create(Self);
  FMnuExpCSV := NovoItem(FPopExportar, nil, 'Tabela (&CSV)', @BtnExpCSVClick);
  FMnuExpSVG := NovoItem(FPopExportar, nil, 'Gráfico (&SVG)', @BtnExpSVGClick);
  FMnuExpImg := NovoItem(FPopExportar, nil, 'Gráfico (&PNG/JPG)', @BtnExpImgClick);
  FMnuExpPDF := NovoItem(FPopExportar, nil, 'Relatório (&PDF)', @BtnExpPDFClick);
  NovoSeparador(FPopExportar);
  FMnuExpMD := NovoItem(FPopExportar, nil, 'Caderno (&Markdown)', @BtnExpMDClick);
  FMnuExpDOCX := NovoItem(FPopExportar, nil, 'Caderno (&Word)', @BtnExpDOCXClick);
  NovoSeparador(FPopExportar);
  FMnuExpOrgSVG := NovoItem(FPopExportar, nil, 'Organograma Funcional (SVG)', @BtnExpOrgSVGClick);
  FMnuExpOrgImg := NovoItem(FPopExportar, nil, 'Organograma Funcional (PNG/JPG)', @BtnExpOrgImgClick);

  // 4. Exibir
  FPopExibir := TPopupMenu.Create(Self);
  FMnuExibirTema := NovoItem(FPopExibir, nil, '&Tema escuro', @BtnTemaClick);
  FMnuExibirTelaCheia := NovoItem(FPopExibir, nil, 'Tela &cheia', @MenuToggleTelaCheiaClick, ShortCut(VK_F11, []));
  NovoSeparador(FPopExibir);
  FMnuExibirCaderno := NovoItem(FPopExibir, nil, '&Caderno de hipóteses', @MenuToggleCadernoClick, ShortCut(VK_B, [ssCtrl]));
  FMnuExibirAnalises := NovoItem(FPopExibir, nil, '&Análises descritivas', @MenuToggleAnalisesClick, ShortCut(VK_D, [ssCtrl]));
  FMnuExibirSimbolos := NovoItem(FPopExibir, nil, '&Barra de símbolos', @MenuToggleSimbolosClick);
  NovoSeparador(FPopExibir);

  FMnuExibirFonte := TMenuItem.Create(Self);
  FMnuExibirFonte.Caption := 'Tamanho da &fonte';
  FPopExibir.Items.Add(FMnuExibirFonte);

  for I := 0 to High(TAMANHOS_FONTE_OPCOES) do
  begin
    FMnuFonteItens[I] := TMenuItem.Create(Self);
    FMnuFonteItens[I].Caption := IntToStr(TAMANHOS_FONTE_OPCOES[I]) + ' pt';
    FMnuFonteItens[I].Tag := TAMANHOS_FONTE_OPCOES[I];
    FMnuFonteItens[I].RadioItem := True;
    FMnuFonteItens[I].GroupIndex := 1;
    FMnuFonteItens[I].OnClick := @MenuFonteItemClick;
    FMnuExibirFonte.Add(FMnuFonteItens[I]);
  end;

  // 5. Ajuda
  FPopAjuda := TPopupMenu.Create(Self);
  FMnuAjudaComoUsar := NovoItem(FPopAjuda, nil, '&Como usar', @MenuComoUsarClick, ShortCut(VK_F1, []));
  FMnuAjudaExemplo := NovoItem(FPopAjuda, nil, 'Abrir &caso de exemplo…', @MenuAbrirExemploClick);
  FMnuAjudaSimbolos := NovoItem(FPopAjuda, nil, '&Símbolos da Análise do Comportamento', @MenuSimbolosClick);
  FMnuAjudaFormato := NovoItem(FPopAjuda, nil, '&Formato do arquivo', @MenuFormatoClick);
  FMnuAjudaAtalhos := NovoItem(FPopAjuda, nil, '&Atalhos', @MenuAtalhosClick);
  NovoSeparador(FPopAjuda);
  FMnuAjudaAtualizacoes := NovoItem(FPopAjuda, nil, 'Verificar &atualizações…', @MenuVerificarAtualizacoesClick);
  FMnuAjudaSobre := NovoItem(FPopAjuda, nil, 'So&bre o BFA', @MenuSobreClick);
end;

function TFormPrincipal.CriarGrupoRotuloControle(FlowPai: TWinControl;
  const TextoRotulo: string; Controle: TControl; out LblCriado: TLabel): TPanel;
begin
  Result := TPanel.Create(Self);
  Result.Parent := FlowPai;
  Result.BevelOuter := bvNone;
  Result.AutoSize := True;
  Result.BorderSpacing.Right := 12;
  Result.BorderSpacing.Top := 3;
  Result.BorderSpacing.Bottom := 3;

  LblCriado := TLabel.Create(Self);
  LblCriado.Parent := Result;
  LblCriado.AutoSize := True;
  LblCriado.Caption := TextoRotulo;
  LblCriado.AnchorSideLeft.Control := Result;
  LblCriado.AnchorSideLeft.Side := asrTop;
  LblCriado.AnchorSideTop.Control := Controle;
  LblCriado.AnchorSideTop.Side := asrCenter;

  Controle.Parent := Result;
  Controle.AnchorSideLeft.Control := LblCriado;
  Controle.AnchorSideLeft.Side := asrRight;
  Controle.BorderSpacing.Left := 6;
  Controle.AnchorSideTop.Control := Result;
  Controle.AnchorSideTop.Side := asrTop;
end;

procedure TFormPrincipal.ConstruirInterface;
var
  I: Integer;
  BtnS: TBotaoPlano;

  function CriarBotaoMenuTopo(const Titulo: string; TagMenu: Integer): TBotaoPlano;
  begin
    Result := CriarBotaoFlow(FFlowMenusEsq, Titulo, 74, 28, @BtnMenuPopupClick, False, 2);
    Result.SemBorda := True;
    Result.Tag := TagMenu;
  end;

begin
  // 1. Barra de menus superior temática + controles de janela à direita
  FPnlBarraMenu := TPanel.Create(Self);
  FPnlBarraMenu.Parent := Self;
  FPnlBarraMenu.Align := alTop;
  FPnlBarraMenu.Height := 34;
  FPnlBarraMenu.BevelOuter := bvNone;

  FPnlControlesJanela := TPanel.Create(Self);
  FPnlControlesJanela.Parent := FPnlBarraMenu;
  FPnlControlesJanela.Align := alRight;
  FPnlControlesJanela.Width := 112;
  FPnlControlesJanela.BevelOuter := bvNone;
  FPnlControlesJanela.Visible := False; // Exibido apenas em tela cheia

  FBtnJanelaMin := CriarBotaoPlano(FPnlControlesJanela, '—', 4, 3, 32, 28, @BtnJanelaMinClick, False);
  FBtnJanelaMin.SemBorda := True;
  FBtnJanelaMin.Hint := 'Minimizar janela';
  FBtnJanelaMin.ShowHint := True;

  FBtnJanelaTelaCheia := CriarBotaoPlano(FPnlControlesJanela, '⛶', 38, 3, 34, 28, @BtnJanelaTelaCheiaClick, False);
  FBtnJanelaTelaCheia.SemBorda := True;
  FBtnJanelaTelaCheia.Hint := 'Alternar tela cheia (F11)';
  FBtnJanelaTelaCheia.ShowHint := True;

  FBtnJanelaFechar := CriarBotaoPlano(FPnlControlesJanela, '✕', 74, 3, 34, 28, @BtnJanelaFecharClick, False);
  FBtnJanelaFechar.SemBorda := True;
  FBtnJanelaFechar.AlertaHover := True;
  FBtnJanelaFechar.Hint := 'Fechar aplicativo';
  FBtnJanelaFechar.ShowHint := True;

  FFlowMenusEsq := TFlowPanel.Create(Self);
  FFlowMenusEsq.Parent := FPnlBarraMenu;
  FFlowMenusEsq.Align := alClient;
  FFlowMenusEsq.BevelOuter := bvNone;
  FFlowMenusEsq.BorderSpacing.Left := 6;

  FBtnMenuArquivo := CriarBotaoMenuTopo('Arquivo', 1);
  FBtnMenuCaso := CriarBotaoMenuTopo('Caso', 2);
  FBtnMenuExportar := CriarBotaoMenuTopo('Exportar', 3);
  FBtnMenuExibir := CriarBotaoMenuTopo('Exibir', 4);
  FBtnMenuAjuda := CriarBotaoMenuTopo('Ajuda', 5);

  // Barra de status limpa
  FStatusBar := TStatusBar.Create(Self);
  FStatusBar.Parent := Self;
  FStatusBar.SimplePanel := True;

  // ScrollBox que ativa rolagem automaticamente caso a janela fique menor que 900x560
  FScrollJanela := TScrollBox.Create(Self);
  FScrollJanela.Parent := Self;
  FScrollJanela.Align := alClient;
  FScrollJanela.BorderStyle := bsNone;
  FScrollJanela.AutoScroll := True;
  FScrollJanela.OnResize := @AjustarAreaRolagemRaiz;

  FPnlRaiz := TPanel.Create(Self);
  FPnlRaiz.Parent := FScrollJanela;
  FPnlRaiz.BevelOuter := bvNone;
  FPnlRaiz.SetBounds(0, 0, LARGURA_MIN_CONTEUDO, ALTURA_MIN_CONTEUDO);

  // Faixa fina do seletor de caso (responsiva via TFlowPanel)
  FFlowBarraCaso := TFlowPanel.Create(Self);
  FFlowBarraCaso.Parent := FPnlRaiz;
  FFlowBarraCaso.Align := alTop;
  FFlowBarraCaso.AutoSize := True;
  FFlowBarraCaso.AutoWrap := True;
  FFlowBarraCaso.BevelOuter := bvNone;
  FFlowBarraCaso.BorderSpacing.Around := 0;

  FCboCasos := TComboBox.Create(Self);
  FCboCasos.Style := csDropDownList;
  FCboCasos.Width := 220;
  FCboCasos.OnChange := @CboCasosChange;
  FPnlGrupoCaso := CriarGrupoRotuloControle(FFlowBarraCaso, '  Caso ativo:', FCboCasos, FLblCaso);
  FLblCaso.Font.Style := [fsBold];

  FLblResumoCaso := TLabel.Create(Self);
  FLblResumoCaso.Parent := FFlowBarraCaso;
  FLblResumoCaso.AutoSize := True;
  FLblResumoCaso.BorderSpacing.Top := 9;
  FLblResumoCaso.BorderSpacing.Bottom := 6;
  FLblResumoCaso.BorderSpacing.Left := 6;
  FLblResumoCaso.Caption := '';

  // Barra opcional de símbolos na tela principal (TFlowPanel que quebra linha quando estreita)
  FFlowLinhaSimbolos := TFlowPanel.Create(Self);
  FFlowLinhaSimbolos.Parent := FPnlRaiz;
  FFlowLinhaSimbolos.Align := alTop;
  FFlowLinhaSimbolos.AutoSize := True;
  FFlowLinhaSimbolos.AutoWrap := True;
  FFlowLinhaSimbolos.BevelOuter := bvNone;
  FFlowLinhaSimbolos.Visible := False;
  for I := Low(SIMBOLOS_AC) to High(SIMBOLOS_AC) do
  begin
    BtnS := CriarBotaoFlow(FFlowLinhaSimbolos, SIMBOLOS_AC[I], 42, 27, @SimboloGlobalClick, False, 4);
    if I = 0 then BtnS.BorderSpacing.Left := 10;
    BtnS.Hint := 'Inserir ' + SIMBOLOS_AC[I] + ' no campo ativo (ou copiar)';
    BtnS.ShowHint := True;
  end;

  FPnlSepTopo := TPanel.Create(Self);
  FPnlSepTopo.Parent := FPnlRaiz;
  FPnlSepTopo.Align := alTop;
  FPnlSepTopo.Height := 1;
  FPnlSepTopo.BevelOuter := bvNone;

  // Corpo principal
  FPnlCorpo := TPanel.Create(Self);
  FPnlCorpo.Parent := FPnlRaiz;
  FPnlCorpo.Align := alClient;
  FPnlCorpo.BevelOuter := bvNone;

  // Borda direita sempre visível para abrir/recolher Caderno de Hipóteses
  FPnlBordaCaderno := TPanel.Create(Self);
  FPnlBordaCaderno.Parent := FPnlCorpo;
  FPnlBordaCaderno.Align := alRight;
  FPnlBordaCaderno.Width := 24;
  FPnlBordaCaderno.BevelOuter := bvNone;
  FPnlBordaCaderno.Left := 10000;

  FBtnToggleCadernoBorda := CriarBotaoPlano(FPnlBordaCaderno, '▶', 2, 8, 20, 88, @MenuToggleCadernoClick, False);
  FBtnToggleCadernoBorda.Hint := 'Recolher / expandir Caderno de Hipóteses (Ctrl+B)';
  FBtnToggleCadernoBorda.ShowHint := True;

  // Painel Lateral Direito Retrátil — Caderno de Hipóteses
  FPnlCaderno := TPanel.Create(Self);
  FPnlCaderno.Parent := FPnlCorpo;
  FPnlCaderno.Align := alRight;
  FPnlCaderno.Width := 340;
  FPnlCaderno.Constraints.MinWidth := 230;
  FPnlCaderno.BevelOuter := bvNone;
  FPnlCaderno.Left := 9000;

  FSplitDireito := TSplitter.Create(Self);
  FSplitDireito.Parent := FPnlCorpo;
  FSplitDireito.Align := alRight;
  FSplitDireito.Width := 5;
  FSplitDireito.MinSize := 230;
  FSplitDireito.Left := 8000;
  FSplitDireito.OnMoved := @SplitDireitoMoved;

  FPnlCadernoHeader := TPanel.Create(Self);
  FPnlCadernoHeader.Parent := FPnlCaderno;
  FPnlCadernoHeader.Align := alTop;
  FPnlCadernoHeader.Height := 34;
  FPnlCadernoHeader.BevelOuter := bvNone;

  FBtnFecharCadernoHeader := CriarBotaoPlano(FPnlCadernoHeader, '▶', 306, 4, 26, 26, @MenuToggleCadernoClick, False);
  FBtnFecharCadernoHeader.Align := alRight;
  FBtnFecharCadernoHeader.Width := 28;
  FBtnFecharCadernoHeader.BorderSpacing.Around := 4;
  FBtnFecharCadernoHeader.Hint := 'Recolher Caderno de Hipóteses (Ctrl+B)';
  FBtnFecharCadernoHeader.ShowHint := True;

  FLblCadernoTitulo := TLabel.Create(Self);
  FLblCadernoTitulo.Parent := FPnlCadernoHeader;
  FLblCadernoTitulo.Align := alClient;
  FLblCadernoTitulo.Layout := tlCenter;
  FLblCadernoTitulo.BorderSpacing.Left := 10;
  FLblCadernoTitulo.Caption := 'Caderno de Hipóteses';
  FLblCadernoTitulo.Font.Style := [fsBold];

  // Rodapé do Caderno: controles quebram linha automaticamente via TFlowPanel
  FPnlCadernoForm := TPanel.Create(Self);
  FPnlCadernoForm.Parent := FPnlCaderno;
  FPnlCadernoForm.Align := alBottom;
  FPnlCadernoForm.Height := 275;
  FPnlCadernoForm.BevelOuter := bvNone;

  FFlowCadernoMeta := TFlowPanel.Create(Self);
  FFlowCadernoMeta.Parent := FPnlCadernoForm;
  FFlowCadernoMeta.Align := alTop;
  FFlowCadernoMeta.AutoSize := True;
  FFlowCadernoMeta.AutoWrap := True;
  FFlowCadernoMeta.BevelOuter := bvNone;
  FFlowCadernoMeta.BorderSpacing.Left := 8;
  FFlowCadernoMeta.BorderSpacing.Right := 8;
  FFlowCadernoMeta.BorderSpacing.Top := 4;

  FCboTipoNota := TComboBox.Create(Self);
  FCboTipoNota.Parent := FFlowCadernoMeta;
  FCboTipoNota.Style := csDropDownList;
  FCboTipoNota.BorderSpacing.Right := 6;
  FCboTipoNota.BorderSpacing.Bottom := 4;
  FCboTipoNota.Hint := 'Tipo da nota no caderno';
  FCboTipoNota.ShowHint := True;
  for I := Low(TIPOS_NOTA) to High(TIPOS_NOTA) do
    FCboTipoNota.Items.Add(NomeTipoNotaAmigavel(TIPOS_NOTA[I]));
  FCboTipoNota.ItemIndex := 0;

  FCboStatusNota := TComboBox.Create(Self);
  FCboStatusNota.Parent := FFlowCadernoMeta;
  FCboStatusNota.Style := csDropDownList;
  FCboStatusNota.BorderSpacing.Right := 8;
  FCboStatusNota.BorderSpacing.Bottom := 4;
  FCboStatusNota.Hint := 'Status da hipótese';
  FCboStatusNota.ShowHint := True;
  for I := Low(STATUS_NOTA) to High(STATUS_NOTA) do
    FCboStatusNota.Items.Add(NomeStatusNotaAmigavel(STATUS_NOTA[I]));
  FCboStatusNota.ItemIndex := 0;

  FLblRefsNota := TLabel.Create(Self);
  FLblRefsNota.Parent := FFlowCadernoMeta;
  FLblRefsNota.AutoSize := True;
  FLblRefsNota.BorderSpacing.Top := 5;
  FLblRefsNota.BorderSpacing.Bottom := 4;
  FLblRefsNota.Caption := 'Refs: —';
  FLblRefsNota.Hint := 'Referências #N extraídas automaticamente do texto';
  FLblRefsNota.ShowHint := True;

  FFlowSimbolosCaderno := TFlowPanel.Create(Self);
  FFlowSimbolosCaderno.Parent := FPnlCadernoForm;
  FFlowSimbolosCaderno.Align := alTop;
  FFlowSimbolosCaderno.AutoSize := True;
  FFlowSimbolosCaderno.AutoWrap := True;
  FFlowSimbolosCaderno.BevelOuter := bvNone;
  FFlowSimbolosCaderno.BorderSpacing.Left := 8;
  FFlowSimbolosCaderno.BorderSpacing.Right := 8;
  for I := Low(SIMBOLOS_AC) to High(SIMBOLOS_AC) do
  begin
    BtnS := CriarBotaoFlow(FFlowSimbolosCaderno, SIMBOLOS_AC[I], 38, 24, @SimboloCadernoClick, False, 3);
    BtnS.BorderSpacing.Top := 2;
    BtnS.BorderSpacing.Bottom := 2;
    BtnS.Hint := 'Inserir ' + SIMBOLOS_AC[I] + ' na nota';
    BtnS.ShowHint := True;
  end;

  FFlowCadernoBotoes := TFlowPanel.Create(Self);
  FFlowCadernoBotoes.Parent := FPnlCadernoForm;
  FFlowCadernoBotoes.Align := alBottom;
  FFlowCadernoBotoes.AutoSize := True;
  FFlowCadernoBotoes.AutoWrap := True;
  FFlowCadernoBotoes.BevelOuter := bvNone;
  FFlowCadernoBotoes.BorderSpacing.Left := 8;
  FFlowCadernoBotoes.BorderSpacing.Right := 8;
  FFlowCadernoBotoes.BorderSpacing.Bottom := 6;

  FBtnNovaNota := CriarBotaoFlow(FFlowCadernoBotoes, '+ Nova nota', 98, 29, @BtnNovaNotaClick, True, 6);
  FBtnSalvarNota := CriarBotaoFlow(FFlowCadernoBotoes, 'Atualizar', 90, 29, @BtnSalvarNotaClick, False, 6);
  FBtnExcluirNota := CriarBotaoFlow(FFlowCadernoBotoes, 'Excluir', 78, 29, @BtnExcluirNotaClick, False, 0);

  FMemoNota := TMemo.Create(Self);
  FMemoNota.Parent := FPnlCadernoForm;
  FMemoNota.Align := alClient;
  FMemoNota.BorderSpacing.Around := 8;
  FMemoNota.ScrollBars := ssAutoVertical;
  FMemoNota.WordWrap := True;
  FMemoNota.OnChange := @MemoNotaChange;

  FLstCaderno := TListBox.Create(Self);
  FLstCaderno.Parent := FPnlCaderno;
  FLstCaderno.Align := alClient;
  FLstCaderno.BorderSpacing.Left := 8;
  FLstCaderno.BorderSpacing.Right := 8;
  FLstCaderno.BorderSpacing.Bottom := 4;
  FLstCaderno.Style := lbOwnerDrawFixed;
  FLstCaderno.ItemHeight := 54;
  FLstCaderno.OnDrawItem := @LstCadernoDrawItem;
  FLstCaderno.OnSelectionChange := @LstCadernoSelectionChange;

  // Abas principais
  FPages := TPageControl.Create(Self);
  FPages.Parent := FPnlCorpo;
  FPages.Align := alClient;
  FPages.OnChange := @PagesMainChange;

  // === ABA 1: TABELA DE CONTINGÊNCIAS ===
  FTabTabela := TTabSheet.Create(FPages);
  FTabTabela.PageControl := FPages;
  FTabTabela.Caption := 'Tabela de Contingências';

  FFlowTabelaTopo := TFlowPanel.Create(Self);
  FFlowTabelaTopo.Parent := FTabTabela;
  FFlowTabelaTopo.Align := alTop;
  FFlowTabelaTopo.AutoSize := True;
  FFlowTabelaTopo.AutoWrap := True;
  FFlowTabelaTopo.BevelOuter := bvNone;
  FFlowTabelaTopo.BorderSpacing.Around := 4;

  FBtnAddLinha := CriarBotaoFlow(FFlowTabelaTopo, '+ Linha', 86, 29, @BtnAddLinhaClick, True, 6);
  FBtnAddLinha.BorderSpacing.Left := 6;
  FBtnEditLinha := CriarBotaoFlow(FFlowTabelaTopo, 'Editar...', 86, 29, @BtnEditLinhaClick, False, 6);
  FBtnDelLinha := CriarBotaoFlow(FFlowTabelaTopo, 'Excluir', 82, 29, @BtnDelLinhaClick, False, 6);
  FBtnHistLinha := CriarBotaoFlow(FFlowTabelaTopo, 'Histórico', 92, 29, @BtnHistLinhaClick, False, 6);
  FBtnVerNoGrafo := CriarBotaoFlow(FFlowTabelaTopo, 'Ver no Grafo', 108, 29, @BtnVerNoGrafoClick, False, 14);

  FEdtFiltroTexto := TEdit.Create(Self);
  FEdtFiltroTexto.Width := 230;
  FEdtFiltroTexto.TextHint := 'Texto, comportamento, fase ou função...';
  FEdtFiltroTexto.OnChange := @EdtFiltroTextoChange;
  FPnlGrupoFiltroTabela := CriarGrupoRotuloControle(FFlowTabelaTopo, 'Filtrar:', FEdtFiltroTexto, FLblFiltro);

  FGrid := TStringGrid.Create(Self);
  FGrid.Parent := FTabTabela;
  FGrid.Align := alClient;
  FGrid.DefaultDrawing := False;
  FGrid.FixedRows := 1;
  FGrid.DefaultRowHeight := 52;
  FGrid.ScrollBars := ssAutoBoth;
  FGrid.ShowHint := True;
  FGrid.Options := FGrid.Options + [
    goEditing, goColSizing, goFixedColSizing, goSmoothScroll,
    goTabs, goThumbTracking, goCellHints, goRowHighlight
  ];
  FGrid.AutoFillColumns := False;
  FGrid.OnSelection := @GridSelection;
  FGrid.OnValidateEntry := @GridValidateEntry;
  FGrid.OnDblClick := @GridDblClick;
  FGrid.OnMouseDown := @GridMouseDown;
  FGrid.OnHeaderSized := @GridHeaderSized;
  FGrid.OnGetCellHint := @GridGetCellHint;
  FGrid.OnDrawCell := @GridDrawCell;
  ConfigurarColunasGrid;

  // === ABA 2: DIAGRAMA A -> R -> C ===
  FTabDiagrama := TTabSheet.Create(FPages);
  FTabDiagrama.PageControl := FPages;
  FTabDiagrama.Caption := 'Diagrama A → R → C';

  FFlowDiagTopo := TFlowPanel.Create(Self);
  FFlowDiagTopo.Parent := FTabDiagrama;
  FFlowDiagTopo.Align := alTop;
  FFlowDiagTopo.AutoSize := True;
  FFlowDiagTopo.AutoWrap := True;
  FFlowDiagTopo.BevelOuter := bvNone;
  FFlowDiagTopo.BorderSpacing.Around := 4;

  FBtnDiagAnt := CriarBotaoFlow(FFlowDiagTopo, '◀ Anterior', 98, 29, @BtnDiagAntClick, False, 6);
  FBtnDiagAnt.BorderSpacing.Left := 6;
  FBtnDiagProx := CriarBotaoFlow(FFlowDiagTopo, 'Próxima ▶', 98, 29, @BtnDiagProxClick, False, 10);
  FBtnDiagEditar := CriarBotaoFlow(FFlowDiagTopo, 'Editar Contingência', 154, 29, @BtnEditLinhaClick, False, 6);
  FBtnDiagGrafo := CriarBotaoFlow(FFlowDiagTopo, 'Focar no Grafo', 120, 29, @BtnVerNoGrafoClick, False, 14);

  FLblDiagInfo := TLabel.Create(Self);
  FLblDiagInfo.Parent := FFlowDiagTopo;
  FLblDiagInfo.AutoSize := True;
  FLblDiagInfo.BorderSpacing.Top := 8;
  FLblDiagInfo.Caption := '';
  FLblDiagInfo.Font.Style := [fsBold];

  FPaintDiagrama := TPaintBox.Create(Self);
  FPaintDiagrama.Parent := FTabDiagrama;
  FPaintDiagrama.Align := alClient;
  FPaintDiagrama.OnPaint := @PaintDiagrama;

  // === ABA 3: ANÁLISES RETRÁTEIS E GRAFO INTERATIVO ===
  FTabGrafo := TTabSheet.Create(FPages);
  FTabGrafo.PageControl := FPages;
  FTabGrafo.Caption := 'Análises e Grafo';

  FPnlBannerClinico := TPanel.Create(Self);
  FPnlBannerClinico.Parent := FTabGrafo;
  FPnlBannerClinico.Align := alTop;
  FPnlBannerClinico.AutoSize := True;
  FPnlBannerClinico.BevelOuter := bvNone;

  FLblBannerClinico := TLabel.Create(Self);
  FLblBannerClinico.Parent := FPnlBannerClinico;
  FLblBannerClinico.Align := alTop;
  FLblBannerClinico.Alignment := taCenter;
  FLblBannerClinico.WordWrap := True;
  FLblBannerClinico.AutoSize := True;
  FLblBannerClinico.BorderSpacing.Around := 6;
  FLblBannerClinico.Caption := AVISO_CLINICO_DESCRITIVO;

  FPnlGrafoCorpo := TPanel.Create(Self);
  FPnlGrafoCorpo.Parent := FTabGrafo;
  FPnlGrafoCorpo.Align := alClient;
  FPnlGrafoCorpo.BevelOuter := bvNone;

  // Borda esquerda sempre visível para recolher/expandir Análises Descritivas
  FPnlBordaAnalises := TPanel.Create(Self);
  FPnlBordaAnalises.Parent := FPnlGrafoCorpo;
  FPnlBordaAnalises.Align := alLeft;
  FPnlBordaAnalises.Width := 24;
  FPnlBordaAnalises.BevelOuter := bvNone;
  FPnlBordaAnalises.Left := 0;

  FBtnToggleAnalisesBorda := CriarBotaoPlano(FPnlBordaAnalises, '◀', 2, 8, 20, 88, @MenuToggleAnalisesClick, False);
  FBtnToggleAnalisesBorda.Hint := 'Recolher / expandir Análises Descritivas (Ctrl+D)';
  FBtnToggleAnalisesBorda.ShowHint := True;

  // Painel esquerdo retrátil: Análises descritivas com quebra de linha, rolagem vertical e cópia
  FPnlAnalises := TPanel.Create(Self);
  FPnlAnalises.Parent := FPnlGrafoCorpo;
  FPnlAnalises.Align := alLeft;
  FPnlAnalises.Width := 280;
  FPnlAnalises.Constraints.MinWidth := 200;
  FPnlAnalises.BevelOuter := bvNone;
  FPnlAnalises.Left := 30;

  FPnlAnalisesTopo := TPanel.Create(Self);
  FPnlAnalisesTopo.Parent := FPnlAnalises;
  FPnlAnalisesTopo.Align := alTop;
  FPnlAnalisesTopo.Height := 36;
  FPnlAnalisesTopo.BevelOuter := bvNone;

  FBtnFecharAnalisesHeader := CriarBotaoPlano(FPnlAnalisesTopo, '◀', 0, 4, 28, 26, @MenuToggleAnalisesClick, False);
  FBtnFecharAnalisesHeader.Align := alRight;
  FBtnFecharAnalisesHeader.Width := 28;
  FBtnFecharAnalisesHeader.BorderSpacing.Around := 4;
  FBtnFecharAnalisesHeader.Hint := 'Recolher Análises Descritivas (Ctrl+D)';
  FBtnFecharAnalisesHeader.ShowHint := True;

  FBtnAtualizarAnalises := CriarBotaoPlano(FPnlAnalisesTopo, 'Atualizar', 0, 4, 74, 26, @BtnAtualizarAnalisesClick, False);
  FBtnAtualizarAnalises.Align := alRight;
  FBtnAtualizarAnalises.Width := 74;
  FBtnAtualizarAnalises.BorderSpacing.Top := 4;
  FBtnAtualizarAnalises.BorderSpacing.Bottom := 4;
  FBtnAtualizarAnalises.Hint := 'Recalcular análises descritivas';
  FBtnAtualizarAnalises.ShowHint := True;

  FLblAnalisesTitulo := TLabel.Create(Self);
  FLblAnalisesTitulo.Parent := FPnlAnalisesTopo;
  FLblAnalisesTitulo.Align := alClient;
  FLblAnalisesTitulo.Layout := tlCenter;
  FLblAnalisesTitulo.BorderSpacing.Left := 8;
  FLblAnalisesTitulo.Caption := 'Análises Descritivas';
  FLblAnalisesTitulo.Font.Style := [fsBold];

  FMemoAnalises := TMemo.Create(Self);
  FMemoAnalises.Parent := FPnlAnalises;
  FMemoAnalises.Align := alClient;
  FMemoAnalises.BorderSpacing.Around := 8;
  FMemoAnalises.ReadOnly := True;
  FMemoAnalises.WordWrap := True;
  FMemoAnalises.ScrollBars := ssAutoVertical;

  FSplitAnalises := TSplitter.Create(Self);
  FSplitAnalises.Parent := FPnlGrafoCorpo;
  FSplitAnalises.Align := alLeft;
  FSplitAnalises.Width := 5;
  FSplitAnalises.MinSize := 200;
  FSplitAnalises.Left := 400;
  FSplitAnalises.OnMoved := @SplitAnalisesMoved;

  // Painel direito: Toolbar responsiva do grafo (TFlowPanel) + TGrafoCanvas
  FPnlGrafoDir := TPanel.Create(Self);
  FPnlGrafoDir.Parent := FPnlGrafoCorpo;
  FPnlGrafoDir.Align := alClient;
  FPnlGrafoDir.Constraints.MinWidth := 260;
  FPnlGrafoDir.BevelOuter := bvNone;

  FFlowGrafoToolbar := TFlowPanel.Create(Self);
  FFlowGrafoToolbar.Parent := FPnlGrafoDir;
  FFlowGrafoToolbar.Align := alTop;
  FFlowGrafoToolbar.AutoSize := True;
  FFlowGrafoToolbar.AutoWrap := True;
  FFlowGrafoToolbar.BevelOuter := bvNone;
  FFlowGrafoToolbar.BorderSpacing.Around := 4;

  FBtnAddLinhaGrafo := CriarBotaoFlow(FFlowGrafoToolbar, '+ Linha', 82, 28, @BtnAddLinhaGrafoClick, True, 6);
  FBtnAddLinhaGrafo.BorderSpacing.Left := 6;
  FBtnAddLinhaGrafo.Hint := 'Criar nova contingência no grafo (também por duplo clique ou botão direito no fundo)';
  FBtnAddLinhaGrafo.ShowHint := True;

  FBtnModoGrafo := CriarBotaoFlow(FFlowGrafoToolbar, 'Cartões | Solto', 124, 28, @BtnModoGrafoClick, False, 5);
  FBtnModoGrafo.Hint := 'Alternar entre modo Cartões e modo Solto (A → R → C independentes)';
  FBtnModoGrafo.ShowHint := True;

  FBtnReunirLinha := CriarBotaoFlow(FFlowGrafoToolbar, 'Reunir linha', 102, 28, @BtnReunirLinhaClick, False, 10);
  FBtnReunirLinha.Hint := 'Reunir os blocos A/R/C da linha selecionada em um cartão';
  FBtnReunirLinha.ShowHint := True;

  FBtnRoteamentoGrafo := CriarBotaoFlow(FFlowGrafoToolbar, 'Seta: Curva', 108, 28, @BtnRoteamentoGrafoClick, False, 5);
  FBtnRoteamentoGrafo.Hint := 'Alternar roteamento automático padrão entre curvas suaves e trajeto ortogonal';
  FBtnRoteamentoGrafo.ShowHint := True;

  FBtnTrajetoAutoGrafo := CriarBotaoFlow(FFlowGrafoToolbar, 'Trajeto auto', 96, 28, @BtnTrajetoAutoGrafoClick, False, 10);
  FBtnTrajetoAutoGrafo.Hint := 'Restaurar a seta selecionada para o roteamento automático';
  FBtnTrajetoAutoGrafo.ShowHint := True;

  FBtnOrganizarAuto := CriarBotaoFlow(FFlowGrafoToolbar, 'Organizar: Livre ▾', 146, 28, @BtnOrganizarAutoClick, False, 5);
  FBtnOrganizarAuto.Hint := 'Escolher organização do grafo: Em camadas (retroalimentação), Linha reta ou Manter livre';
  FBtnOrganizarAuto.ShowHint := True;

  FPopOrganizarGrafo := TPopupMenu.Create(Self);
  FMnuOrgEmCamadas := TMenuItem.Create(FPopOrganizarGrafo);
  FMnuOrgEmCamadas.Caption := 'Organizar: Em camadas (retroalimentação)';
  FMnuOrgEmCamadas.RadioItem := True;
  FMnuOrgEmCamadas.GroupIndex := 1;
  FMnuOrgEmCamadas.OnClick := @MnuOrgEmCamadasClick;
  FPopOrganizarGrafo.Items.Add(FMnuOrgEmCamadas);

  FMnuOrgLinhaReta := TMenuItem.Create(FPopOrganizarGrafo);
  FMnuOrgLinhaReta.Caption := 'Organizar: Linha reta (sequencial)';
  FMnuOrgLinhaReta.RadioItem := True;
  FMnuOrgLinhaReta.GroupIndex := 1;
  FMnuOrgLinhaReta.OnClick := @MnuOrgLinhaRetaClick;
  FPopOrganizarGrafo.Items.Add(FMnuOrgLinhaReta);

  FMnuOrgManterLivre := TMenuItem.Create(FPopOrganizarGrafo);
  FMnuOrgManterLivre.Caption := '-';
  FPopOrganizarGrafo.Items.Add(FMnuOrgManterLivre);

  FMnuOrgManterLivre := TMenuItem.Create(FPopOrganizarGrafo);
  FMnuOrgManterLivre.Caption := 'Manter livre (preservar posições manuais)';
  FMnuOrgManterLivre.RadioItem := True;
  FMnuOrgManterLivre.GroupIndex := 1;
  FMnuOrgManterLivre.Checked := True;
  FMnuOrgManterLivre.OnClick := @MnuOrgManterLivreClick;
  FPopOrganizarGrafo.Items.Add(FMnuOrgManterLivre);

  FBtnAjustarTela := CriarBotaoFlow(FFlowGrafoToolbar, 'Ajustar tela', 96, 28, @BtnAjustarTelaClick, False, 5);
  FBtnZoomIn := CriarBotaoFlow(FFlowGrafoToolbar, '+', 30, 28, @BtnZoomInClick, False, 4);
  FBtnZoomOut := CriarBotaoFlow(FFlowGrafoToolbar, '-', 30, 28, @BtnZoomOutClick, False, 8);
  FBtnDesfazer := CriarBotaoFlow(FFlowGrafoToolbar, 'Desfazer', 78, 28, @BtnDesfazerClick, False, 4);
  FBtnRefazer := CriarBotaoFlow(FFlowGrafoToolbar, 'Refazer', 74, 28, @BtnRefazerClick, False, 10);

  FChkSnapGrade := TCheckBox.Create(Self);
  FChkSnapGrade.Parent := FFlowGrafoToolbar;
  FChkSnapGrade.Caption := 'Grade';
  FChkSnapGrade.Checked := True;
  FChkSnapGrade.BorderSpacing.Top := 7;
  FChkSnapGrade.BorderSpacing.Right := 8;
  FChkSnapGrade.OnChange := @ChkSnapGradeChange;

  FChkMinimapa := TCheckBox.Create(Self);
  FChkMinimapa.Parent := FFlowGrafoToolbar;
  FChkMinimapa.Caption := 'Mapa';
  FChkMinimapa.Checked := True;
  FChkMinimapa.BorderSpacing.Top := 7;
  FChkMinimapa.BorderSpacing.Right := 12;
  FChkMinimapa.OnChange := @ChkMinimapaChange;

  FCboFiltroCompGrafo := TComboBox.Create(Self);
  FCboFiltroCompGrafo.Style := csDropDownList;
  FCboFiltroCompGrafo.Width := 160;
  FCboFiltroCompGrafo.OnChange := @CboFiltroCompGrafoChange;
  FPnlGrupoFiltroComp := CriarGrupoRotuloControle(FFlowGrafoToolbar, 'Comportamento:', FCboFiltroCompGrafo, FLblFiltroCompGrafo);
  FPnlGrupoFiltroComp.BorderSpacing.Left := 6;

  FCboFiltroFaseGrafo := TComboBox.Create(Self);
  FCboFiltroFaseGrafo.Style := csDropDownList;
  FCboFiltroFaseGrafo.Width := 135;
  FCboFiltroFaseGrafo.OnChange := @CboFiltroFaseGrafoChange;
  FPnlGrupoFiltroFase := CriarGrupoRotuloControle(FFlowGrafoToolbar, 'Fase:', FCboFiltroFaseGrafo, FLblFiltroFaseGrafo);

  FEdtFiltroGrafo := TEdit.Create(Self);
  FEdtFiltroGrafo.Width := 155;
  FEdtFiltroGrafo.TextHint := 'Destacar nós...';
  FEdtFiltroGrafo.OnChange := @EdtFiltroGrafoChange;
  FPnlGrupoFiltroTxtGrafo := CriarGrupoRotuloControle(FFlowGrafoToolbar, 'Texto:', FEdtFiltroGrafo, FLblFiltroGrafo);

  FGrafo := TGrafoCanvas.Create(Self);
  FGrafo.Parent := FPnlGrafoDir;
  FGrafo.Align := alClient;
  FGrafo.OnSelecionarNo := @GrafoSelecionarNo;
  FGrafo.OnEditarNo := @GrafoEditarNo;
  FGrafo.OnDuplicarNo := @GrafoDuplicarNo;
  FGrafo.OnCriarNo := @GrafoCriarNo;
  FGrafo.OnExcluirNo := @GrafoExcluirNo;
  FGrafo.OnAlterado := @GrafoAlterado;
  FGrafo.OnEstruturaAlterada := @GrafoEstruturaAlterada;
  FGrafo.OnAvisoGrafo := @GrafoAviso;
  FGrafo.OnEditarSeta := @GrafoEditarSeta;

  // === ABA 4: PINPOINTS & OBM (OBSERVAR -> INTERVIR -> OBSERVAR) ===
  ConstruirAbaOBM;

  // === ABA 5: QUADRO BRANCO INDEPENDENTE (100% isolado do caso clínico) ===
  ConstruirAbaQuadroBranco;

  FPages.ActivePage := FTabTabela;
end;

procedure TFormPrincipal.AjustarAreaRolagemRaiz(Sender: TObject);
var
  CW, CH, NovoW, NovoH: Integer;
begin
  if (FScrollJanela = nil) or (FPnlRaiz = nil) then Exit;
  CW := FScrollJanela.ClientWidth;
  CH := FScrollJanela.ClientHeight;

  if CW >= LARGURA_MIN_CONTEUDO then
  begin
    FScrollJanela.HorzScrollBar.Position := 0;
    FPnlRaiz.Left := 0;
    NovoW := CW;
  end
  else
    NovoW := LARGURA_MIN_CONTEUDO;

  if CH >= ALTURA_MIN_CONTEUDO then
  begin
    FScrollJanela.VertScrollBar.Position := 0;
    FPnlRaiz.Top := 0;
    NovoH := CH;
  end
  else
    NovoH := ALTURA_MIN_CONTEUDO;

  if (FPnlRaiz.Width <> NovoW) or (FPnlRaiz.Height <> NovoH) then
  begin
    FPnlRaiz.Width := NovoW;
    FPnlRaiz.Height := NovoH;
  end;

  AjustarLimitesPaineisLaterais;
end;

procedure TFormPrincipal.AjustarLimitesPaineisLaterais;
var
  LargTotal, MaxCad, MaxAna: Integer;
begin
  if (FPnlCorpo = nil) or (FPnlCaderno = nil) or (FPnlAnalises = nil) then Exit;
  LargTotal := Max(LARGURA_MIN_CONTEUDO, FPnlCorpo.ClientWidth);

  // Garante que Caderno e Análises possam ficar abertos juntos preservando >= 330 px para o grafo
  if FDoc.Configuracoes.CadernoAberto and FDoc.Configuracoes.AnalisesAberto then
    MaxCad := Max(240, (LargTotal - 360) div 2)
  else
    MaxCad := Max(260, LargTotal - 420);

  if FPnlCaderno.Visible and (FPnlCaderno.Width > MaxCad) then
    FPnlCaderno.Width := MaxCad;

  if FDoc.Configuracoes.CadernoAberto then
    MaxAna := Max(205, LargTotal - FPnlCaderno.Width - 360)
  else
    MaxAna := Max(220, LargTotal - 380);

  if FPnlAnalises.Visible and (FPnlAnalises.Width > MaxAna) then
    FPnlAnalises.Width := MaxAna;
end;

procedure TFormPrincipal.AjustarLarguraCombo(Cbo: TComboBox; MinLarg, MaxLarg: Integer);
var
  I, WMax, WItem: Integer;
begin
  if Cbo = nil then Exit;
  Canvas.Font.Assign(Font);
  WMax := 0;
  for I := 0 to Cbo.Items.Count - 1 do
  begin
    WItem := LarguraTextoAC(Canvas, Cbo.Items[I]);
    if WItem > WMax then WMax := WItem;
  end;
  Cbo.Width := EnsureRange(WMax + 46, MinLarg, MaxLarg);
end;

procedure TFormPrincipal.AplicarTemaEmDialogo(Dlg: TForm);
var
  Escuro: Boolean;
  CorFundo, CorInput, CorTexto: TColor;

  procedure AplicarRecursivo(Pai: TWinControl);
  var
    K: Integer;
    Ctrl: TControl;
  begin
    for K := 0 to Pai.ControlCount - 1 do
    begin
      Ctrl := Pai.Controls[K];
      if Ctrl is TBotaoPlano then
        TBotaoPlano(Ctrl).TemaEscuro := Escuro
      else if (Ctrl is TEdit) or (Ctrl is TMemo) or (Ctrl is TListBox) or (Ctrl is TComboBox) then
      begin
        Ctrl.Color := CorInput;
        Ctrl.Font.Color := CorTexto;
      end
      else if Ctrl is TPanel then
      begin
        TPanel(Ctrl).Color := CorFundo;
        TPanel(Ctrl).Font.Color := CorTexto;
        AplicarRecursivo(TPanel(Ctrl));
      end
      else if Ctrl is TScrollBox then
      begin
        TScrollBox(Ctrl).Color := CorFundo;
        TScrollBox(Ctrl).Font.Color := CorTexto;
        AplicarRecursivo(TScrollBox(Ctrl));
      end
      else if (Ctrl is TLabel) or (Ctrl is TCheckBox) then
        Ctrl.Font.Color := CorTexto
      else if Ctrl is TWinControl then
        AplicarRecursivo(TWinControl(Ctrl));
    end;
  end;

begin
  if (Dlg = nil) or (FDoc = nil) then Exit;
  Escuro := FDoc.Configuracoes.TemaEscuro;
  if Escuro then
  begin
    CorFundo := $00241E1A;
    CorInput := $00322A24;
    CorTexto := $00F7F2ED;
  end
  else
  begin
    CorFundo := $00FAF7F5;
    CorInput := clWhite;
    CorTexto := $002C201A;
  end;

  Dlg.Font.Assign(Font);
  Dlg.Color := CorFundo;
  Dlg.Font.Color := CorTexto;
  if not Icon.Empty then
    Dlg.Icon.Assign(Icon);
  AplicarRecursivo(Dlg);
end;

function CalcularLinhasQuebradasTexto(C: TCanvas; const Texto: string; LarguraDisp: Integer): Integer;
var
  SL: TStringList;
  I, J, Len, StartPos, Linhas, LargAtual, LargPal, LargEsp: Integer;
  Linha, Palavra: string;
begin
  Result := 1;
  if (Trim(Texto) = '') or (LarguraDisp <= 16) then Exit;

  SL := TStringList.Create;
  try
    SL.Text := StringReplace(Texto, #13#10, #10, [rfReplaceAll]);
    if SL.Count = 0 then Exit;

    LargEsp := Max(3, C.TextWidth(' '));
    Linhas := 0;

    for I := 0 to SL.Count - 1 do
    begin
      Linha := TrimRight(SL[I]);
      if Linha = '' then
      begin
        Inc(Linhas);
        Continue;
      end;

      Inc(Linhas);
      LargAtual := 0;
      Len := Length(Linha);
      J := 1;
      while J <= Len do
      begin
        while (J <= Len) and (Linha[J] in [' ', #9]) do
          Inc(J);
        if J > Len then Break;
        StartPos := J;
        while (J <= Len) and not (Linha[J] in [' ', #9]) do
          Inc(J);
        Palavra := Copy(Linha, StartPos, J - StartPos);
        LargPal := C.TextWidth(Palavra);

        if LargAtual = 0 then
        begin
          if LargPal > LarguraDisp then
          begin
            Inc(Linhas, (LargPal - 1) div LarguraDisp);
            LargAtual := LargPal mod LarguraDisp;
            if LargAtual = 0 then LargAtual := LarguraDisp;
          end
          else
            LargAtual := LargPal;
        end
        else if LargAtual + LargEsp + LargPal <= LarguraDisp then
          Inc(LargAtual, LargEsp + LargPal)
        else
        begin
          Inc(Linhas);
          if LargPal > LarguraDisp then
          begin
            Inc(Linhas, (LargPal - 1) div LarguraDisp);
            LargAtual := LargPal mod LarguraDisp;
            if LargAtual = 0 then LargAtual := LarguraDisp;
          end
          else
            LargAtual := LargPal;
        end;
      end;
    end;

    Result := Max(1, Linhas);
  finally
    SL.Free;
  end;
end;

procedure TFormPrincipal.ConfigurarColunasGrid;

  function AddColScroll(const Titulo: string; Largura: Integer): TGridColumn;
  begin
    Result := FGrid.Columns.Add;
    Result.Title.Caption := Titulo;
    Result.Width := Largura;
  end;

var
  ColFunc: TGridColumn;
  I: Integer;
begin
  FGrid.Columns.Clear;
  FGrid.ColCount := 2;
  FGrid.FixedCols := 2;

  AddColScroll('Fase', LARGURAS_COLUNAS_PADRAO[2]);
  AddColScroll('Comportamento', LARGURAS_COLUNAS_PADRAO[3]).ButtonStyle := cbsPickList;
  AddColScroll('Antecedente', LARGURAS_COLUNAS_PADRAO[4]);
  AddColScroll('Resposta', LARGURAS_COLUNAS_PADRAO[5]);
  AddColScroll('Consequência', LARGURAS_COLUNAS_PADRAO[6]);

  ColFunc := AddColScroll('Função', LARGURAS_COLUNAS_PADRAO[7]);
  ColFunc.ButtonStyle := cbsPickList;
  for I := Low(FUNCOES_PADRAO) to High(FUNCOES_PADRAO) do
    ColFunc.PickList.Add(FUNCOES_PADRAO[I]);

  AddColScroll('MO / Obs.', LARGURAS_COLUNAS_PADRAO[8]);

  FGrid.Cells[0, 0] := '#';
  FGrid.Cells[1, 0] := 'Data';
  AplicarLargurasColunasSalvas;
end;

function TFormPrincipal.CalcularLarguraMinimaColunaGrid(ColIdx: Integer): Integer;
const
  ROTULOS_FUNCAO_MIN: array[0..4] of string = (
    'Reforço positivo',
    'Reforço negativo',
    'Punição positiva',
    'Punição negativa',
    'Automático/Sensorial'
  );
var
  Titulo: string;
  WHeader, WMax, WItem, I: Integer;
begin
  Result := 80;
  if FGrid = nil then Exit;

  if ColIdx < FGrid.FixedCols then
    Titulo := FGrid.Cells[ColIdx, 0]
  else if (ColIdx - FGrid.FixedCols >= 0) and (ColIdx - FGrid.FixedCols < FGrid.Columns.Count) then
    Titulo := FGrid.Columns[ColIdx - FGrid.FixedCols].Title.Caption
  else
    Titulo := '';

  Canvas.Font.Assign(FGrid.TitleFont);
  Canvas.Font.Style := [fsBold];
  WHeader := Canvas.TextWidth(Titulo) + 26;

  case ColIdx of
    0: Result := Max(50, WHeader);
    1:
      begin
        Canvas.Font.Assign(FGrid.Font);
        Result := Max(Max(104, WHeader), Canvas.TextWidth('2026-12-31') + 24);
      end;
    7:
      begin
        Canvas.Font.Assign(FGrid.Font);
        Canvas.Font.Style := [fsBold];
        WMax := 0;
        for I := Low(ROTULOS_FUNCAO_MIN) to High(ROTULOS_FUNCAO_MIN) do
        begin
          WItem := LarguraTextoAC(Canvas, ROTULOS_FUNCAO_MIN[I]);
          if WItem > WMax then WMax := WItem;
        end;
        if FCasoAtual <> nil then
        begin
          for I := 0 to FCasoAtual.Linhas.Count - 1 do
          begin
            if Trim(FCasoAtual.Linhas[I].Funcao) <> '' then
            begin
              WItem := Min(240, LarguraTextoAC(Canvas, Trim(FCasoAtual.Linhas[I].Funcao)));
              if WItem > WMax then WMax := WItem;
            end;
          end;
        end;
        // Margem esquerda/direita da célula + padding interno da pílula
        Result := Max(Max(158, WHeader), WMax + 34);
      end;
    8: Result := Max(160, WHeader);
    else
      Result := Max(96, WHeader);
  end;
end;

procedure TFormPrincipal.GarantirLargurasMinimasGrid;
var
  I, MinW: Integer;
  AntUI: Boolean;
begin
  if (FGrid = nil) or (FGrid.ColCount < NUM_COLUNAS_TABELA) then Exit;
  AntUI := FAtualizandoUI;
  FAtualizandoUI := True;
  try
    MinW := CalcularLarguraMinimaColunaGrid(0);
    if FGrid.ColWidths[0] < MinW then
      FGrid.ColWidths[0] := MinW;

    MinW := CalcularLarguraMinimaColunaGrid(1);
    if FGrid.ColWidths[1] < MinW then
      FGrid.ColWidths[1] := MinW;

    for I := 0 to FGrid.Columns.Count - 1 do
    begin
      MinW := CalcularLarguraMinimaColunaGrid(I + FGrid.FixedCols);
      if FGrid.Columns[I].Width < MinW then
        FGrid.Columns[I].Width := MinW;
    end;
  finally
    FAtualizandoUI := AntUI;
  end;
end;

procedure TFormPrincipal.AjustarAlturasLinhasGrid;
var
  R, C, LinhasCel, MaxLinhas, AltLinhaTxt, AltMin, AltMax, LargDisp: Integer;
begin
  if FGrid = nil then Exit;

  Canvas.Font.Assign(FGrid.Font);
  AltLinhaTxt := Max(14, Canvas.TextHeight('Ag') + 2);
  AltMin := FGrid.DefaultRowHeight;
  AltMax := Max(AltMin, AltLinhaTxt * 7 + 16);

  FGrid.BeginUpdate;
  try
    for R := 1 to FGrid.RowCount - 1 do
    begin
      MaxLinhas := 1;
      for C := 2 to FGrid.ColCount - 1 do
      begin
        if C = 7 then Continue; // Coluna Função é pílula de 1 linha
        if Trim(FGrid.Cells[C, R]) = '' then Continue;
        if C = 3 then
          LargDisp := Max(40, FGrid.ColWidths[C] - 34) // espaço do marcador circular
        else
          LargDisp := Max(40, FGrid.ColWidths[C] - 20);
        LinhasCel := CalcularLinhasQuebradasTexto(Canvas, FGrid.Cells[C, R], LargDisp);
        if LinhasCel > MaxLinhas then
          MaxLinhas := LinhasCel;
      end;
      FGrid.RowHeights[R] := EnsureRange(MaxLinhas * AltLinhaTxt + 14, AltMin, AltMax);
    end;
  finally
    FGrid.EndUpdate;
  end;
end;

procedure TFormPrincipal.AplicarLargurasColunasSalvas;
var
  I: Integer;
begin
  if FDoc = nil then Exit;
  FAtualizandoUI := True;
  try
    if FGrid.ColCount >= NUM_COLUNAS_TABELA then
    begin
      FGrid.ColWidths[0] := FDoc.Configuracoes.LargurasColunas[0];
      FGrid.ColWidths[1] := FDoc.Configuracoes.LargurasColunas[1];
      for I := 0 to FGrid.Columns.Count - 1 do
        FGrid.Columns[I].Width := FDoc.Configuracoes.LargurasColunas[I + 2];
    end;
  finally
    FAtualizandoUI := False;
  end;
  GarantirLargurasMinimasGrid;
end;

procedure TFormPrincipal.SalvarLargurasColunasAtuais;
var
  I: Integer;
begin
  if FAtualizandoUI or (FDoc = nil) or (FGrid.ColCount < NUM_COLUNAS_TABELA) then Exit;
  for I := 0 to NUM_COLUNAS_TABELA - 1 do
    FDoc.Configuracoes.LargurasColunas[I] := FGrid.ColWidths[I];
end;

procedure TFormPrincipal.AtualizarTituloJanela;
var
  BaseTitulo: string;
begin
  if FCaminhoArquivo <> '' then
    BaseTitulo := 'BFA — ' + ExtractFileName(FCaminhoArquivo)
  else
    BaseTitulo := 'BFA';

  if FModificado then
    Caption := BaseTitulo + ' *'
  else
    Caption := BaseTitulo;
end;

procedure TFormPrincipal.AtualizarResumoCasoBarra;
var
  ObsCurta: string;
begin
  if FCasoAtual = nil then
  begin
    FLblResumoCaso.Caption := 'Nenhum caso selecionado';
    Exit;
  end;

  ObsCurta := StringReplace(Trim(FCasoAtual.Observacoes), LineEnding, ' ', [rfReplaceAll]);
  if Length(ObsCurta) > 68 then
    ObsCurta := CortarUTF8Seguro(ObsCurta, 68) + '…';

  if ObsCurta <> '' then
    FLblResumoCaso.Caption := Format('%d contingências  •  %d comportamentos  •  %d notas%s   —   %s',
      [FCasoAtual.Linhas.Count, FCasoAtual.Comportamentos.Count, FCasoAtual.Notas.Count,
       IfThen(FCasoAtual.Pinpoints.Count > 0, Format('  •  %d pinpoints', [FCasoAtual.Pinpoints.Count]), ''),
       ObsCurta])
  else
    FLblResumoCaso.Caption := Format('%d contingências  •  %d comportamentos  •  %d notas%s',
      [FCasoAtual.Linhas.Count, FCasoAtual.Comportamentos.Count, FCasoAtual.Notas.Count,
       IfThen(FCasoAtual.Pinpoints.Count > 0, Format('  •  %d pinpoints', [FCasoAtual.Pinpoints.Count]), '')]);
end;

procedure TFormPrincipal.MarcarModificado(Valor: Boolean);
begin
  FModificado := Valor;
  AtualizarTituloJanela;
  AtualizarResumoCasoBarra;
end;

function TFormPrincipal.ConfirmarDescartarAlteracoes: Boolean;
var
  Resp: Integer;
begin
  Result := True;
  if (not FModificado) and (not FDetalhesPinpointSujos) then Exit;

  Resp := MessageDlg(
    'Alterações não salvas',
    'Existem alterações não salvas no arquivo atual. Deseja salvar antes de continuar?',
    mtConfirmation,
    [mbYes, mbNo, mbCancel],
    0
  );
  case Resp of
    mrYes:
      begin
        BtnSalvarClick(nil);
        Result := not FModificado;
      end;
    mrNo: Result := True;
    else Result := False;
  end;
end;

procedure TFormPrincipal.AplicarTamanhoFonte;
var
  Tam, I: Integer;
begin
  Tam := EnsureRange(FDoc.Configuracoes.TamanhoFonte, 9, 16);
  Font.Name := NomeFonteSistema;
  Font.Size := Tam;

  FGrid.Font.Name := NomeFonteSistema;
  FGrid.Font.Size := Tam;
  FGrid.TitleFont.Name := NomeFonteSistema;
  FGrid.TitleFont.Size := Tam;
  FGrid.TitleFont.Style := [fsBold];
  FGrid.DefaultRowHeight := Max(50, Tam * 5 + 4);
  FGrid.RowHeights[0] := Max(34, Tam * 3 + 6);
  GarantirLargurasMinimasGrid;
  AjustarAlturasLinhasGrid;

  FLstCaderno.Font.Size := Tam;
  FLstCaderno.ItemHeight := Max(54, Tam * 5 + 6);
  FMemoNota.Font.Size := Tam;
  FMemoAnalises.Font.Size := Tam;
  FGrafo.TamanhoFonteBase := Tam;
  if FOrganogramaCanvas <> nil then
    FOrganogramaCanvas.TamanhoFonteBase := Tam;
  if FPaintOBMOrgLegenda <> nil then
    FPaintOBMOrgLegenda.Invalidate;
  if FTabQuadroBranco <> nil then
    AplicarEstiloQuadroBranco;

  // Garante altura e largura consistentes para todos os dropdowns (TComboBox)
  FCboCasos.Font.Size := Tam;
  FCboTipoNota.Font.Size := Tam;
  FCboStatusNota.Font.Size := Tam;
  FCboFiltroCompGrafo.Font.Size := Tam;
  FCboFiltroFaseGrafo.Font.Size := Tam;

  AjustarLarguraCombo(FCboCasos, 180, 290);
  AjustarLarguraCombo(FCboTipoNota, 150, 250);
  AjustarLarguraCombo(FCboStatusNota, 118, 190);
  AjustarLarguraCombo(FCboFiltroCompGrafo, 145, 260);
  AjustarLarguraCombo(FCboFiltroFaseGrafo, 125, 220);

  if FGridOBMQueixas <> nil then
  begin
    FGridOBMQueixas.Font.Name := NomeFonteSistema;
    FGridOBMQueixas.Font.Size := Tam;
    FGridOBMQueixas.TitleFont.Name := NomeFonteSistema;
    FGridOBMQueixas.TitleFont.Size := Tam;
    FGridOBMQueixas.TitleFont.Style := [fsBold];
    FGridOBMQueixas.DefaultRowHeight := Max(48, Tam * 5 + 2);
    FGridOBMQueixas.RowHeights[0] := Max(32, Tam * 3 + 4);
    FGridOBMQueixas.Invalidate;
  end;
  if FGridOBMPinpoints <> nil then
  begin
    FGridOBMPinpoints.Font.Name := NomeFonteSistema;
    FGridOBMPinpoints.Font.Size := Tam;
    FGridOBMPinpoints.TitleFont.Name := NomeFonteSistema;
    FGridOBMPinpoints.TitleFont.Size := Tam;
    FGridOBMPinpoints.TitleFont.Style := [fsBold];
    FGridOBMPinpoints.DefaultRowHeight := Max(48, Tam * 5 + 2);
    FGridOBMPinpoints.RowHeights[0] := Max(32, Tam * 3 + 4);
    FGridOBMPinpoints.Invalidate;
  end;
  if FGridOBMTimeline <> nil then
  begin
    FGridOBMTimeline.Font.Name := NomeFonteSistema;
    FGridOBMTimeline.Font.Size := Tam;
    FGridOBMTimeline.TitleFont.Name := NomeFonteSistema;
    FGridOBMTimeline.TitleFont.Size := Tam;
    FGridOBMTimeline.TitleFont.Style := [fsBold];
    FGridOBMTimeline.DefaultRowHeight := Max(48, Tam * 5 + 2);
    FGridOBMTimeline.RowHeights[0] := Max(32, Tam * 3 + 4);
    FGridOBMTimeline.Invalidate;
  end;
  if FGridOBMIntervencoes <> nil then
  begin
    FGridOBMIntervencoes.Font.Name := NomeFonteSistema;
    FGridOBMIntervencoes.Font.Size := Tam;
    FGridOBMIntervencoes.TitleFont.Name := NomeFonteSistema;
    FGridOBMIntervencoes.TitleFont.Size := Tam;
    FGridOBMIntervencoes.TitleFont.Style := [fsBold];
    FGridOBMIntervencoes.DefaultRowHeight := Max(48, Tam * 5 + 2);
    FGridOBMIntervencoes.RowHeights[0] := Max(32, Tam * 3 + 4);
    FGridOBMIntervencoes.Invalidate;
  end;
  if FCboOBMPinpointTimeline <> nil then
  begin
    FCboOBMPinpointTimeline.Font.Size := Tam;
    AjustarLarguraCombo(FCboOBMPinpointTimeline, 220, 420);
  end;
  AjustarTodosGridsOBM;

  for I := 0 to High(FMnuFonteItens) do
    FMnuFonteItens[I].Checked := (FMnuFonteItens[I].Tag = Tam);

  FGrid.Invalidate;
  FLstCaderno.Invalidate;
  FPaintDiagrama.Invalidate;
end;

procedure TFormPrincipal.AtualizarVisibilidadeCaderno;
var
  Aberto: Boolean;
begin
  Aberto := FDoc.Configuracoes.CadernoAberto;
  FMnuExibirCaderno.Checked := Aberto;

  if Aberto then
  begin
    FPnlCaderno.Width := EnsureRange(FDoc.Configuracoes.LarguraCaderno, 230, 720);
    FPnlCaderno.Visible := True;
    FSplitDireito.Visible := True;
    FPnlBordaCaderno.Left := 10000;
    FPnlCaderno.Left := 9000;
    FSplitDireito.Left := 8000;
    FBtnToggleCadernoBorda.Caption := '▶';
  end
  else
  begin
    if FPnlCaderno.Visible and (FPnlCaderno.Width >= 230) then
      FDoc.Configuracoes.LarguraCaderno := FPnlCaderno.Width;
    FSplitDireito.Visible := False;
    FPnlCaderno.Visible := False;
    FBtnToggleCadernoBorda.Caption := '◀';
  end;
  AjustarLimitesPaineisLaterais;
end;

procedure TFormPrincipal.AtualizarVisibilidadeAnalises;
var
  Aberto: Boolean;
begin
  Aberto := FDoc.Configuracoes.AnalisesAberto;
  FMnuExibirAnalises.Checked := Aberto;

  if Aberto then
  begin
    FPnlAnalises.Width := EnsureRange(FDoc.Configuracoes.LarguraAnalises, 200, 680);
    FPnlAnalises.Visible := True;
    FSplitAnalises.Visible := True;
    FPnlBordaAnalises.Left := 0;
    FPnlAnalises.Left := 30;
    FSplitAnalises.Left := 400;
    FBtnToggleAnalisesBorda.Caption := '◀';
  end
  else
  begin
    if FPnlAnalises.Visible and (FPnlAnalises.Width >= 200) then
      FDoc.Configuracoes.LarguraAnalises := FPnlAnalises.Width;
    FSplitAnalises.Visible := False;
    FPnlAnalises.Visible := False;
    FBtnToggleAnalisesBorda.Caption := '▶';
  end;
  AjustarLimitesPaineisLaterais;
end;

procedure TFormPrincipal.AtualizarVisibilidadeBarraSimbolos;
begin
  FFlowLinhaSimbolos.Visible := FDoc.Configuracoes.MostrarBarraSimbolos;
  FMnuExibirSimbolos.Checked := FDoc.Configuracoes.MostrarBarraSimbolos;
  AtualizarVisibilidadeMultiCasos;
end;

procedure TFormPrincipal.AtualizarVisibilidadeMultiCasos;
var
  MultiCasos: Boolean;
begin
  MultiCasos := (FDoc <> nil) and (FDoc.Casos.Count > 1);
  if FMnuCasoNovo <> nil then
    FMnuCasoNovo.Visible := MultiCasos;
  if FFlowBarraCaso <> nil then
    FFlowBarraCaso.Visible := MultiCasos;
  if FPnlSepTopo <> nil then
    FPnlSepTopo.Visible := MultiCasos or ((FFlowLinhaSimbolos <> nil) and FFlowLinhaSimbolos.Visible);
end;

procedure TFormPrincipal.ResetarEstadoTrocaDocumento;
begin
  FAtualizandoUI := True;
  try
    if (FGrid <> nil) and FGrid.EditorMode then
      FGrid.EditorMode := False;
    FFiltroIndices := nil;
    FLinhaDiagramaId := '';
    FPinpointSelOBMId := '';
    FDetalhesPinpointSujos := False;

    if FEdtFiltroTexto <> nil then
      FEdtFiltroTexto.Text := '';
    if FEdtFiltroGrafo <> nil then
      FEdtFiltroGrafo.Text := '';

    if FGrafo <> nil then
    begin
      FGrafo.TextoFiltro := '';
      FGrafo.FiltroComportamentoId := '';
      FGrafo.FiltroFase := '';
      FGrafo.LimparSelecaoEInteracao;
      FGrafo.LimparUndoRedo;
      FGrafo.ResetZoom;
    end;
    if FOrganogramaCanvas <> nil then
    begin
      FOrganogramaCanvas.LimparSelecaoEInteracao;
      FOrganogramaCanvas.ResetZoom;
    end;

    if (FCboFiltroCompGrafo <> nil) and (FCboFiltroCompGrafo.Items.Count > 0) then
      FCboFiltroCompGrafo.ItemIndex := 0;
    if (FCboFiltroFaseGrafo <> nil) and (FCboFiltroFaseGrafo.Items.Count > 0) then
      FCboFiltroFaseGrafo.ItemIndex := 0;

    if FLstCaderno <> nil then
    begin
      FLstCaderno.Items.Clear;
      FLstCaderno.ItemIndex := -1;
    end;
    if (FCboTipoNota <> nil) and (FCboTipoNota.Items.Count > 0) then
      FCboTipoNota.ItemIndex := 0;
    if (FCboStatusNota <> nil) and (FCboStatusNota.Items.Count > 0) then
      FCboStatusNota.ItemIndex := 0;
    if FMemoNota <> nil then
      FMemoNota.Clear;
    if FLblRefsNota <> nil then
      FLblRefsNota.Caption := 'Refs: —';
  finally
    FAtualizandoUI := False;
  end;
end;

function TFormPrincipal.NomeBaseArquivoSugerido: string;
begin
  if (FCasoAtual <> nil) and (Trim(FCasoAtual.Codigo) <> '') then
    Result := Trim(FCasoAtual.Codigo)
  else if FCaminhoArquivo <> '' then
    Result := ChangeFileExt(ExtractFileName(FCaminhoArquivo), '')
  else
    Result := 'analise_funcional';
end;

procedure TFormPrincipal.AplicarTema;
var
  Escuro: Boolean;
  CorBarraMenu, CorFundo, CorPainel, CorBorda, CorTexto, CorTextoSec, CorInput, CorGridAlt, CorGridFix, CorGridLine: TColor;

  procedure PropagarTemaControles(Raiz: TWinControl);
  var
    K: Integer;
    Ctrl: TControl;
  begin
    for K := 0 to Raiz.ControlCount - 1 do
    begin
      Ctrl := Raiz.Controls[K];
      if Ctrl is TBotaoPlano then
        TBotaoPlano(Ctrl).TemaEscuro := Escuro
      else if Ctrl is TComboBox then
      begin
        Ctrl.Color := CorInput;
        Ctrl.Font.Color := CorTexto;
      end
      else if (Ctrl is TLabel) and (Ctrl <> FLblBannerClinico) and (Ctrl <> FLblResumoCaso) and
              (Ctrl <> FLblRefsNota) and (Ctrl <> FLblBannerOBM) and (Ctrl <> FLblOBMResumo) and
              (Ctrl <> FLblOBMPinDetStatus) then
        Ctrl.Font.Color := CorTexto
      else if Ctrl is TCheckBox then
        Ctrl.Font.Color := CorTexto
      else if Ctrl is TWinControl then
        PropagarTemaControles(TWinControl(Ctrl));
    end;
  end;

begin
  Escuro := FDoc.Configuracoes.TemaEscuro;
  FMnuExibirTema.Checked := Escuro;

  if Escuro then
  begin
    CorBarraMenu := $00231E1A;
    CorFundo := $001E1916;
    CorPainel := $0028221D;
    CorBorda := $0040372F;
    CorTexto := $00F7F2ED;
    CorTextoSec := $00BDB0A4;
    CorInput := $00322A24;
    CorGridAlt := $002B241E;
    CorGridFix := $00382F28;
    CorGridLine := $004A3F36;
    FPnlBannerClinico.Color := $003A2918;
    FLblBannerClinico.Font.Color := $00FFD4A6;
    if FPnlBannerOBM <> nil then FPnlBannerOBM.Color := $003A2918;
    if FLblBannerOBM <> nil then FLblBannerOBM.Font.Color := $00FFD4A6;
  end
  else
  begin
    CorBarraMenu := $00F7F4F0;
    CorFundo := $00FAF7F5;
    CorPainel := clWhite;
    CorBorda := $00DFD6CC;
    CorTexto := $00241C16;
    CorTextoSec := $006A5C4F;
    CorInput := clWhite;
    CorGridAlt := $00FCF9F7;
    CorGridFix := $00F3ECE5;
    CorGridLine := $00E0D7CE;
    FPnlBannerClinico.Color := $00FCEFE2;
    FLblBannerClinico.Font.Color := $00753A08;
    if FPnlBannerOBM <> nil then FPnlBannerOBM.Color := $00FCEFE2;
    if FLblBannerOBM <> nil then FLblBannerOBM.Font.Color := $00753A08;
  end;

  Color := CorFundo;
  Font.Color := CorTexto;

  FPnlBarraMenu.Color := CorBarraMenu;
  FFlowMenusEsq.Color := CorBarraMenu;
  FPnlControlesJanela.Color := CorBarraMenu;

  FScrollJanela.Color := CorFundo;
  FPnlRaiz.Color := CorFundo;

  FFlowBarraCaso.Color := CorPainel;
  FPnlGrupoCaso.Color := CorPainel;
  FFlowLinhaSimbolos.Color := CorPainel;
  FPnlSepTopo.Color := CorBorda;
  FLblResumoCaso.Font.Color := CorTextoSec;

  FPnlCorpo.Color := CorFundo;
  FPnlBordaCaderno.Color := CorPainel;
  FPnlBordaAnalises.Color := CorPainel;
  FSplitDireito.Color := CorBorda;
  FSplitAnalises.Color := CorBorda;

  FFlowTabelaTopo.Color := CorPainel;
  FPnlGrupoFiltroTabela.Color := CorPainel;
  FFlowDiagTopo.Color := CorPainel;
  FPnlAnalises.Color := CorPainel;
  FPnlAnalisesTopo.Color := CorPainel;
  FPnlGrafoDir.Color := CorFundo;
  FFlowGrafoToolbar.Color := CorPainel;
  FPnlGrupoFiltroComp.Color := CorPainel;
  FPnlGrupoFiltroFase.Color := CorPainel;
  FPnlGrupoFiltroTxtGrafo.Color := CorPainel;

  FPnlCaderno.Color := CorPainel;
  FPnlCadernoHeader.Color := CorPainel;
  FPnlCadernoForm.Color := CorPainel;
  FFlowCadernoMeta.Color := CorPainel;
  FFlowSimbolosCaderno.Color := CorPainel;
  FFlowCadernoBotoes.Color := CorPainel;
  FLblRefsNota.Font.Color := CorTextoSec;

  FGrid.Color := CorInput;
  FGrid.AlternateColor := CorGridAlt;
  FGrid.FixedColor := CorGridFix;
  FGrid.GridLineColor := CorGridLine;
  FGrid.Font.Color := CorTexto;
  FGrid.TitleFont.Color := CorTexto;

  FMemoAnalises.Color := CorInput;
  FMemoAnalises.Font.Color := CorTexto;

  FLstCaderno.Color := CorInput;
  FLstCaderno.Font.Color := CorTexto;

  FMemoNota.Color := CorInput;
  FMemoNota.Font.Color := CorTexto;

  FEdtFiltroTexto.Color := CorInput;
  FEdtFiltroTexto.Font.Color := CorTexto;

  FEdtFiltroGrafo.Color := CorInput;
  FEdtFiltroGrafo.Font.Color := CorTexto;

  // Tema da aba Pinpoints & OBM
  if FFlowOBMTopo <> nil then FFlowOBMTopo.Color := CorPainel;
  if FLblOBMResumo <> nil then FLblOBMResumo.Font.Color := CorTextoSec;
  if FFlowOBMQueixasTopo <> nil then FFlowOBMQueixasTopo.Color := CorPainel;
  if FPnlOBMPinCorpo <> nil then FPnlOBMPinCorpo.Color := CorFundo;
  if FPnlOBMPinLista <> nil then FPnlOBMPinLista.Color := CorPainel;
  if FFlowOBMPinTopo <> nil then FFlowOBMPinTopo.Color := CorPainel;
  if FSplitOBMPinpoints <> nil then FSplitOBMPinpoints.Color := CorBorda;
  if FPnlOBMPinDetalhe <> nil then FPnlOBMPinDetalhe.Color := CorFundo;
  if FPnlOBMPinDetTopo <> nil then FPnlOBMPinDetTopo.Color := CorPainel;
  if FLblOBMPinDetStatus <> nil then
  begin
    if FDetalhesPinpointSujos then
    begin
      if Escuro then FLblOBMPinDetStatus.Font.Color := $00FFD4A6 else FLblOBMPinDetStatus.Font.Color := $009E4A08;
    end
    else
      FLblOBMPinDetStatus.Font.Color := CorTextoSec;
  end;
  if FScrollOBMPinDet <> nil then FScrollOBMPinDet.Color := CorFundo;
  if FPnlOBMPinDetConteudo <> nil then FPnlOBMPinDetConteudo.Color := CorFundo;
  if FFlowOBMTimelineTopo <> nil then FFlowOBMTimelineTopo.Color := CorPainel;
  if FPnlGrupoOBMPinTimeline <> nil then FPnlGrupoOBMPinTimeline.Color := CorPainel;
  if FFlowOBMIntervTopo <> nil then FFlowOBMIntervTopo.Color := CorPainel;

  if FGridOBMQueixas <> nil then
  begin
    FGridOBMQueixas.Color := CorInput;
    FGridOBMQueixas.AlternateColor := CorGridAlt;
    FGridOBMQueixas.FixedColor := CorGridFix;
    FGridOBMQueixas.GridLineColor := CorGridLine;
    FGridOBMQueixas.Font.Color := CorTexto;
    FGridOBMQueixas.TitleFont.Color := CorTexto;
    FGridOBMQueixas.Invalidate;
  end;
  if FGridOBMPinpoints <> nil then
  begin
    FGridOBMPinpoints.Color := CorInput;
    FGridOBMPinpoints.AlternateColor := CorGridAlt;
    FGridOBMPinpoints.FixedColor := CorGridFix;
    FGridOBMPinpoints.GridLineColor := CorGridLine;
    FGridOBMPinpoints.Font.Color := CorTexto;
    FGridOBMPinpoints.TitleFont.Color := CorTexto;
    FGridOBMPinpoints.Invalidate;
  end;
  if FGridOBMTimeline <> nil then
  begin
    FGridOBMTimeline.Color := CorInput;
    FGridOBMTimeline.AlternateColor := CorGridAlt;
    FGridOBMTimeline.FixedColor := CorGridFix;
    FGridOBMTimeline.GridLineColor := CorGridLine;
    FGridOBMTimeline.Font.Color := CorTexto;
    FGridOBMTimeline.TitleFont.Color := CorTexto;
    FGridOBMTimeline.Invalidate;
  end;
  if FGridOBMIntervencoes <> nil then
  begin
    FGridOBMIntervencoes.Color := CorInput;
    FGridOBMIntervencoes.AlternateColor := CorGridAlt;
    FGridOBMIntervencoes.FixedColor := CorGridFix;
    FGridOBMIntervencoes.GridLineColor := CorGridLine;
    FGridOBMIntervencoes.Font.Color := CorTexto;
    FGridOBMIntervencoes.TitleFont.Color := CorTexto;
    FGridOBMIntervencoes.Invalidate;
  end;

  if FMemPinDescricao <> nil then
  begin
    FMemPinDescricao.Color := CorInput;          FMemPinDescricao.Font.Color := CorTexto;
    FEdtPinPessoaFuncao.Color := CorInput;       FEdtPinPessoaFuncao.Font.Color := CorTexto;
    FEdtPinMedidaPossivel.Color := CorInput;     FEdtPinMedidaPossivel.Font.Color := CorTexto;
    FMemPinImportancia.Color := CorInput;        FMemPinImportancia.Font.Color := CorTexto;
    FMemPinJustificativa.Color := CorInput;      FMemPinJustificativa.Font.Color := CorTexto;
    FMemPinDefOp.Color := CorInput;              FMemPinDefOp.Font.Color := CorTexto;
    FEdtPinUnidade.Color := CorInput;            FEdtPinUnidade.Font.Color := CorTexto;
    FEdtPinFonteDados.Color := CorInput;         FEdtPinFonteDados.Font.Color := CorTexto;
    FEdtPinFrequencia.Color := CorInput;         FEdtPinFrequencia.Font.Color := CorTexto;
    FMemPinLinhaBase.Color := CorInput;          FMemPinLinhaBase.Font.Color := CorTexto;
    FMemPinIndicadoresCtx.Color := CorInput;     FMemPinIndicadoresCtx.Font.Color := CorTexto;
    FMemPinCriterioMelhora.Color := CorInput;    FMemPinCriterioMelhora.Font.Color := CorTexto;
    FEdtPinManutencao.Color := CorInput;         FEdtPinManutencao.Font.Color := CorTexto;
    FMemPinEfeitoColateral.Color := CorInput;    FMemPinEfeitoColateral.Font.Color := CorTexto;
    FMemPinResultadosEsp.Color := CorInput;      FMemPinResultadosEsp.Font.Color := CorTexto;
  end;

  PropagarTemaControles(Self);
  FGrafo.TemaEscuro := Escuro;
  if FOrganogramaCanvas <> nil then
    FOrganogramaCanvas.TemaEscuro := Escuro;
  if FPnlOBMOrgLegenda <> nil then
  begin
    FPnlOBMOrgLegenda.Color := CorPainel;
    FPaintOBMOrgLegenda.Invalidate;
  end;
  if FFlowOBMOrgTopo <> nil then
    FFlowOBMOrgTopo.Color := CorPainel;
  if FTabQuadroBranco <> nil then
    AplicarEstiloQuadroBranco;
  FGrid.Invalidate;
  FLstCaderno.Invalidate;
  FPaintDiagrama.Invalidate;
end;

procedure TFormPrincipal.CarregarCasosCombo;
var
  I, IdxSel: Integer;
  RotuloCaso: string;
begin
  FAtualizandoUI := True;
  try
    FCboCasos.Items.Clear;
    IdxSel := -1;
    for I := 0 to FDoc.Casos.Count - 1 do
    begin
      RotuloCaso := Trim(FDoc.Casos[I].Codigo);
      if RotuloCaso = '' then
        RotuloCaso := Format('(Caso %d sem nome)', [I + 1]);
      FCboCasos.Items.AddObject(RotuloCaso, FDoc.Casos[I]);
      if FDoc.Casos[I] = FCasoAtual then
        IdxSel := I;
    end;
    if (IdxSel < 0) and (FCboCasos.Items.Count > 0) then
      IdxSel := 0;
    FCboCasos.ItemIndex := IdxSel;
    AjustarLarguraCombo(FCboCasos, 180, 290);
  finally
    FAtualizandoUI := False;
  end;
  AtualizarVisibilidadeMultiCasos;
end;

procedure TFormPrincipal.AtualizarFiltrosGrafoCombos;
var
  I: Integer;
  FaseTxt, SelCompId, SelFase: string;
  FasesUnicas: TStringList;
begin
  FAtualizandoUI := True;
  FasesUnicas := TStringList.Create;
  try
    FasesUnicas.CaseSensitive := False;

    SelCompId := FGrafo.FiltroComportamentoId;
    SelFase := FGrafo.FiltroFase;

    FCboFiltroCompGrafo.Items.Clear;
    FCboFiltroCompGrafo.Items.AddObject('(Todos)', nil);
    FCboFiltroCompGrafo.ItemIndex := 0;

    FCboFiltroFaseGrafo.Items.Clear;
    FCboFiltroFaseGrafo.Items.Add('(Todas)');
    FCboFiltroFaseGrafo.ItemIndex := 0;

    if FCasoAtual <> nil then
    begin
      for I := 0 to FCasoAtual.Comportamentos.Count - 1 do
      begin
        FCboFiltroCompGrafo.Items.AddObject(FCasoAtual.Comportamentos[I].Nome, FCasoAtual.Comportamentos[I]);
        if FCasoAtual.Comportamentos[I].Id = SelCompId then
          FCboFiltroCompGrafo.ItemIndex := I + 1;
      end;

      for I := 0 to FCasoAtual.Linhas.Count - 1 do
      begin
        FaseTxt := Trim(FCasoAtual.Linhas[I].Fase);
        if (FaseTxt <> '') and (FasesUnicas.IndexOf(FaseTxt) < 0) then
          FasesUnicas.Add(FaseTxt);
      end;

      for I := 0 to FasesUnicas.Count - 1 do
      begin
        FCboFiltroFaseGrafo.Items.Add(FasesUnicas[I]);
        if SameText(FasesUnicas[I], SelFase) then
          FCboFiltroFaseGrafo.ItemIndex := I + 1;
      end;
    end;

    if FCboFiltroCompGrafo.ItemIndex = 0 then
      FGrafo.FiltroComportamentoId := '';
    if FCboFiltroFaseGrafo.ItemIndex = 0 then
      FGrafo.FiltroFase := '';

    AjustarLarguraCombo(FCboFiltroCompGrafo, 145, 260);
    AjustarLarguraCombo(FCboFiltroFaseGrafo, 125, 220);
  finally
    FasesUnicas.Free;
    FAtualizandoUI := False;
  end;
end;

procedure TFormPrincipal.SelecionarCasoAtual(Caso: TCaso);
begin
  FCasoAtual := Caso;
  if FCasoAtual <> nil then
    FDoc.Configuracoes.UltimoCasoId := FCasoAtual.Id;

  FLinhaDiagramaId := '';
  FPinpointSelOBMId := '';
  FDetalhesPinpointSujos := False;
  if (FCasoAtual <> nil) and (FCasoAtual.Linhas.Count > 0) then
    FLinhaDiagramaId := FCasoAtual.Linhas[0].Id;

  CarregarCasosCombo;
  FGrafo.Caso := FCasoAtual;
  if FOrganogramaCanvas <> nil then
    FOrganogramaCanvas.Caso := FCasoAtual;
  FGrafo.ModoSolto := FDoc.Configuracoes.ModoGrafoSolto;
  FGrafo.RoteamentoOrtogonal := FDoc.Configuracoes.RoteamentoOrtogonal;
  FGrafo.SnapGrade := FDoc.Configuracoes.SnapGrade;
  FGrafo.TamanhoGrade := FDoc.Configuracoes.TamanhoGrade;
  FGrafo.MostrarMinimapa := FDoc.Configuracoes.MostrarMinimapa;
  FChkSnapGrade.Checked := FDoc.Configuracoes.SnapGrade;
  FChkMinimapa.Checked := FDoc.Configuracoes.MostrarMinimapa;

  AtualizarTudo;
end;

procedure TFormPrincipal.AtualizarPickListsGrid;
var
  ColComp: TGridColumn;
  I: Integer;
begin
  if FGrid.Columns.Count < 2 then Exit;
  ColComp := FGrid.Columns[1];
  ColComp.PickList.Clear;
  ColComp.PickList.Add('');
  if FCasoAtual <> nil then
    for I := 0 to FCasoAtual.Comportamentos.Count - 1 do
      ColComp.PickList.Add(FCasoAtual.Comportamentos[I].Nome);
end;

procedure TFormPrincipal.AtualizarGrid;
var
  I, Row, Qtd: Integer;
  L: TLinha;
  Comp: TComportamento;
  NomeComp, Filtro, MoObs: string;
  Combina: Boolean;
begin
  AtualizarPickListsGrid;

  FGrid.BeginUpdate;
  FAtualizandoUI := True;
  try
    FFiltroIndices := nil;
    FGrid.Cells[0, 0] := '#';
    FGrid.Cells[1, 0] := 'Data';

    if FCasoAtual = nil then
    begin
      FGrid.RowCount := 1;
      Exit;
    end;

    Filtro := LowerCase(Trim(FEdtFiltroTexto.Text));
    Qtd := 0;

    for I := 0 to FCasoAtual.Linhas.Count - 1 do
    begin
      L := FCasoAtual.Linhas[I];
      Comp := FCasoAtual.BuscarComportamentoPorId(L.ComportamentoId);
      if Comp <> nil then NomeComp := Comp.Nome else NomeComp := '';

      if Filtro = '' then
        Combina := True
      else
        Combina :=
          (Pos(Filtro, LowerCase(L.Antecedente)) > 0) or
          (Pos(Filtro, LowerCase(L.Resposta)) > 0) or
          (Pos(Filtro, LowerCase(L.Consequencia)) > 0) or
          (Pos(Filtro, LowerCase(L.Funcao)) > 0) or
          (Pos(Filtro, LowerCase(L.Fase)) > 0) or
          (Pos(Filtro, LowerCase(NomeComp)) > 0) or
          (Pos(Filtro, LowerCase(L.OperacaoMotivadora)) > 0) or
          (Pos(Filtro, LowerCase(L.Observacoes)) > 0) or
          (Pos(Filtro, '#' + IntToStr(L.NumeroCurto)) > 0);

      if Combina then
      begin
        SetLength(FFiltroIndices, Qtd + 1);
        FFiltroIndices[Qtd] := I;
        Inc(Qtd);
      end;
    end;

    FGrid.RowCount := Qtd + 1;
    for I := 0 to Qtd - 1 do
    begin
      Row := I + 1;
      L := FCasoAtual.Linhas[FFiltroIndices[I]];
      Comp := FCasoAtual.BuscarComportamentoPorId(L.ComportamentoId);
      if Comp <> nil then NomeComp := Comp.Nome else NomeComp := '';

      MoObs := Trim(L.OperacaoMotivadora);
      if Trim(L.Observacoes) <> '' then
      begin
        if MoObs <> '' then MoObs := MoObs + ' | ';
        MoObs := MoObs + Trim(L.Observacoes);
      end;

      FGrid.Cells[0, Row] := '#' + IntToStr(L.NumeroCurto);
      FGrid.Cells[1, Row] := L.Data;
      FGrid.Cells[2, Row] := L.Fase;
      FGrid.Cells[3, Row] := NomeComp;
      FGrid.Cells[4, Row] := L.Antecedente;
      FGrid.Cells[5, Row] := L.Resposta;
      FGrid.Cells[6, Row] := L.Consequencia;
      FGrid.Cells[7, Row] := L.Funcao;
      FGrid.Cells[8, Row] := MoObs;
    end;
  finally
    FAtualizandoUI := False;
    FGrid.EndUpdate;
  end;
  GarantirLargurasMinimasGrid;
  AjustarAlturasLinhasGrid;
  FGrid.Invalidate;
end;

procedure TFormPrincipal.AtualizarAnalises;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    PreencherResumoAnalises(FCasoAtual, SL);
    FMemoAnalises.Lines.BeginUpdate;
    try
      FMemoAnalises.Lines.Assign(SL);
    finally
      FMemoAnalises.Lines.EndUpdate;
    end;
    FMemoAnalises.SelStart := 0;
  finally
    SL.Free;
  end;
end;

procedure TFormPrincipal.AtualizarCaderno;
var
  I, IdxSel: Integer;
  Nota: TNotaCaderno;
begin
  FAtualizandoUI := True;
  try
    IdxSel := FLstCaderno.ItemIndex;
    FLstCaderno.Items.Clear;
    if FCasoAtual = nil then Exit;

    for I := 0 to FCasoAtual.Notas.Count - 1 do
    begin
      Nota := FCasoAtual.Notas[I];
      FLstCaderno.Items.AddObject(Nota.Texto, Nota);
    end;

    if (IdxSel >= 0) and (IdxSel < FLstCaderno.Items.Count) then
      FLstCaderno.ItemIndex := IdxSel;
  finally
    FAtualizandoUI := False;
  end;
  FLstCaderno.Invalidate;
end;

procedure TFormPrincipal.AtualizarEstadoBotoesGrafo;
begin
  FBtnDesfazer.Enabled := FGrafo.PodeDesfazer;
  FBtnRefazer.Enabled := FGrafo.PodeRefazer;
  if FBtnOBMDesfazer <> nil then FBtnOBMDesfazer.Enabled := FGrafo.PodeDesfazer;
  if FBtnOBMRefazer <> nil then FBtnOBMRefazer.Enabled := FGrafo.PodeRefazer;
  FBtnModoGrafo.Ativo := FGrafo.ModoSolto;
  if FBtnRoteamentoGrafo <> nil then
  begin
    FBtnRoteamentoGrafo.Ativo := FGrafo.RoteamentoOrtogonal;
    if FGrafo.RoteamentoOrtogonal then
      FBtnRoteamentoGrafo.Caption := 'Seta: Ortog.'
    else
      FBtnRoteamentoGrafo.Caption := 'Seta: Curva';
  end;

  if FBtnOrganizarAuto <> nil then
  begin
    case FGrafo.ModoOrganizacao of
      mogEmCamadas:
        begin
          FBtnOrganizarAuto.Caption := 'Organizar: Camadas ▾';
          FBtnOrganizarAuto.Ativo := True;
        end;
      mogLinhaReta:
        begin
          FBtnOrganizarAuto.Caption := 'Organizar: Linha ▾';
          FBtnOrganizarAuto.Ativo := True;
        end;
    else
      begin
        FBtnOrganizarAuto.Caption := 'Organizar: Livre ▾';
        FBtnOrganizarAuto.Ativo := False;
      end;
    end;
    if FMnuOrgEmCamadas <> nil then
      FMnuOrgEmCamadas.Checked := (FGrafo.ModoOrganizacao = mogEmCamadas);
    if FMnuOrgLinhaReta <> nil then
      FMnuOrgLinhaReta.Checked := (FGrafo.ModoOrganizacao = mogLinhaReta);
    if FMnuOrgManterLivre <> nil then
      FMnuOrgManterLivre.Checked := (FGrafo.ModoOrganizacao = mogLivre);
  end;

  if FGrafo.ModoSolto then
    FBtnModoGrafo.Caption := 'Modo: Solto'
  else
    FBtnModoGrafo.Caption := 'Cartões | Solto';

  if FGrafo.LinhaSelecionada <> nil then
  begin
    if FGrafo.LinhaSelecionadaEstaSolta then
      FBtnReunirLinha.Caption := 'Reunir linha'
    else
      FBtnReunirLinha.Caption := 'Separar linha';
    FBtnReunirLinha.Enabled := True;
  end
  else if FGrafo.ModoSolto then
  begin
    FBtnReunirLinha.Caption := 'Reunir linha';
    FBtnReunirLinha.Enabled := True;
  end
  else
  begin
    FBtnReunirLinha.Caption := 'Separar linha';
    FBtnReunirLinha.Enabled := False;
  end;
end;

procedure TFormPrincipal.AtualizarTudo;
begin
  AtualizarGrid;
  AtualizarAnalises;
  AtualizarCaderno;
  AtualizarOBM;
  AtualizarFiltrosGrafoCombos;
  AtualizarEstadoBotoesGrafo;
  AtualizarResumoCasoBarra;
  FGrafo.Invalidate;
  FPaintDiagrama.Invalidate;
end;

function TFormPrincipal.ObterLinhaSelecionadaGrid: TLinha;
var
  IdxVis, IdxReal: Integer;
begin
  Result := nil;
  if (FCasoAtual = nil) or (FGrid.Row < 1) then Exit;
  IdxVis := FGrid.Row - 1;
  if (IdxVis >= 0) and (IdxVis < Length(FFiltroIndices)) then
  begin
    IdxReal := FFiltroIndices[IdxVis];
    if (IdxReal >= 0) and (IdxReal < FCasoAtual.Linhas.Count) then
      Result := FCasoAtual.Linhas[IdxReal];
  end;
end;

function TFormPrincipal.ObterLinhaDiagrama: TLinha;
begin
  Result := nil;
  if FCasoAtual = nil then Exit;
  if FLinhaDiagramaId <> '' then
    Result := FCasoAtual.BuscarLinhaPorId(FLinhaDiagramaId);
  if Result = nil then
    Result := ObterLinhaSelecionadaGrid;
  if (Result = nil) and (FCasoAtual.Linhas.Count > 0) then
    Result := FCasoAtual.Linhas[0];
end;

procedure TFormPrincipal.SincronizarSelecaoLinha(L: TLinha);
var
  I: Integer;
begin
  if L = nil then Exit;
  FLinhaDiagramaId := L.Id;
  FGrafo.LinhaSelecionada := L;

  for I := 0 to High(FFiltroIndices) do
    if FCasoAtual.Linhas[FFiltroIndices[I]].Id = L.Id then
    begin
      FAtualizandoUI := True;
      try
        FGrid.Row := I + 1;
      finally
        FAtualizandoUI := False;
      end;
      FGrid.Invalidate;
      Break;
    end;

  AtualizarEstadoBotoesGrafo;
  FPaintDiagrama.Invalidate;
end;

procedure TFormPrincipal.FormShowHandler(Sender: TObject);
begin
  FJanelaPronta := True;
  AjustarAreaRolagemRaiz(Self);
  if (not FTamanhoCLIAtivo) and (FEstadoPendenteShow = 'maximizada') then
    WindowState := wsMaximized;
end;

procedure TFormPrincipal.FormResizeHandler(Sender: TObject);
begin
  if FJanelaPronta and (not FEmTelaCheia) and (WindowState = wsNormal) then
    FBoundsNormais := BoundsRect;
  AjustarAreaRolagemRaiz(Self);
end;

procedure TFormPrincipal.FormWindowStateChangeHandler(Sender: TObject);
begin
  if FJanelaPronta and (not FEmTelaCheia) and (WindowState = wsNormal) then
    FBoundsNormais := BoundsRect;
end;

procedure TFormPrincipal.FormCloseQueryHandler(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := ConfirmarDescartarAlteracoes;
  if CanClose and (FTabQuadroBranco <> nil) and FModificadoQuadroBranco then
    CanClose := QBConfirmarDescartarAlteracoes;
  if CanClose and (FDoc <> nil) then
  begin
    SalvarLargurasColunasAtuais;
    CapturarGeometriaJanelaParaConfig;
    SalvarPreferenciasLocais(FDoc.Configuracoes);
  end;
end;

procedure TFormPrincipal.FormKeyDownHandler(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  // Tela cheia: F11 alterna, Esc sai
  if (Key = VK_F11) and (Shift = []) then
  begin
    AlternarTelaCheia;
    Key := 0;
    Exit;
  end;

  if (Key = VK_ESCAPE) and (Shift = []) and FEmTelaCheia then
  begin
    if not (FGrid.EditorMode) then
    begin
      DefinirTelaCheia(False);
      Key := 0;
      Exit;
    end;
  end;

  if (Key = VK_F1) and (Shift = []) then
  begin
    if (ActiveControl <> nil) and
       ((ActiveControl.Parent = FFlowLinhaSimbolos) or (ActiveControl.Parent = FFlowSimbolosCaderno)) then
      AbrirDialogoAjuda(2)
    else
      AbrirDialogoAjuda(0);
    Key := 0;
    Exit;
  end;

  // Quando a aba Quadro Branco estiver ativa (e foco fora de campo de texto), seus atalhos são 100% isolados do caso clínico
  if (FPages <> nil) and (FTabQuadroBranco <> nil) and (FPages.ActivePage = FTabQuadroBranco) then
  begin
    if not (ActiveControl is TCustomEdit) then
    begin
      QBFormKeyDown(Sender, Key, Shift);
      if Key = 0 then Exit;
    end;
  end;

  // Atalhos de menu com Ctrl
  if ssCtrl in Shift then
  begin
    if (Key = VK_S) and (ssShift in Shift) then
    begin
      MenuSalvarComoClick(nil);
      Key := 0;
    end
    else if (Key = VK_S) and (not (ssShift in Shift)) then
    begin
      BtnSalvarClick(nil);
      Key := 0;
    end
    else if Key = VK_O then
    begin
      BtnAbrirClick(nil);
      Key := 0;
    end
    else if Key = VK_N then
    begin
      MenuNovoArquivoClick(nil);
      Key := 0;
    end
    else if Key = VK_B then
    begin
      MenuToggleCadernoClick(nil);
      Key := 0;
    end
    else if Key = VK_D then
    begin
      MenuToggleAnalisesClick(nil);
      Key := 0;
    end
    else if (Key = VK_Z) and (not (ssShift in Shift)) and
            (not ((ActiveControl is TCustomEdit) and (not TCustomEdit(ActiveControl).ReadOnly))) then
    begin
      BtnDesfazerClick(nil);
      Key := 0;
    end
    else if (((Key = VK_Y) and (not (ssShift in Shift))) or ((Key = VK_Z) and (ssShift in Shift))) and
            (not ((ActiveControl is TCustomEdit) and (not TCustomEdit(ActiveControl).ReadOnly))) then
    begin
      BtnRefazerClick(nil);
      Key := 0;
    end;
  end
  else if ssAlt in Shift then
  begin
    // Atalhos Alt+A/C/X/E/J para abrir menus suspensos pelo teclado
    case Key of
      VK_A: begin BtnMenuPopupClick(FBtnMenuArquivo); Key := 0; end;
      VK_C: begin BtnMenuPopupClick(FBtnMenuCaso); Key := 0; end;
      VK_X: begin BtnMenuPopupClick(FBtnMenuExportar); Key := 0; end;
      VK_E: begin BtnMenuPopupClick(FBtnMenuExibir); Key := 0; end;
      VK_J: begin BtnMenuPopupClick(FBtnMenuAjuda); Key := 0; end;
      VK_Q:
        begin
          if (FPages <> nil) and (FTabQuadroBranco <> nil) then
          begin
            FPages.ActivePage := FTabQuadroBranco;
            ReposicionarPainelZoomQB;
          end;
          Key := 0;
        end;
    end;
  end;
end;

procedure TFormPrincipal.BtnMenuPopupClick(Sender: TObject);
var
  Btn: TControl;
  Pt: TPoint;
  Pop: TPopupMenu;
begin
  if not (Sender is TControl) then Exit;
  Btn := TControl(Sender);
  case Btn.Tag of
    1: Pop := FPopArquivo;
    2: Pop := FPopCaso;
    3: Pop := FPopExportar;
    4: Pop := FPopExibir;
    5: Pop := FPopAjuda;
    else Pop := nil;
  end;
  if Pop = nil then Exit;
  Pt := Btn.Parent.ClientToScreen(Point(Btn.Left, Btn.Top + Btn.Height));
  Pop.PopUp(Pt.X, Pt.Y);
end;

procedure TFormPrincipal.BtnJanelaMinClick(Sender: TObject);
begin
  Application.Minimize;
end;

procedure TFormPrincipal.BtnJanelaTelaCheiaClick(Sender: TObject);
begin
  AlternarTelaCheia;
end;

procedure TFormPrincipal.BtnJanelaFecharClick(Sender: TObject);
begin
  Close;
end;

procedure TFormPrincipal.MenuNovoArquivoClick(Sender: TObject);
var
  NovoDoc: TDocumentoAC;
begin
  if not ConfirmarDescartarAlteracoes then Exit;

  SalvarLargurasColunasAtuais;
  CapturarGeometriaJanelaParaConfig;
  NovoDoc := CriarDocumentoInicial;
  NovoDoc.Configuracoes.CopiarPreferenciasDe(FDoc.Configuracoes);
  NovoDoc.Configuracoes.UltimoCasoId := NovoDoc.Casos[0].Id;
  NovoDoc.Configuracoes.ModoGrafoSolto := False;

  FCasoAtual := nil;
  FreeAndNil(FDoc);
  FDoc := NovoDoc;
  FCaminhoArquivo := '';
  FSenhaAtual := '';

  ResetarEstadoTrocaDocumento;
  SelecionarCasoAtual(FDoc.Casos[0]);
  AplicarLargurasColunasSalvas;
  AplicarTamanhoFonte;
  AtualizarVisibilidadeCaderno;
  AtualizarVisibilidadeAnalises;
  AtualizarVisibilidadeBarraSimbolos;
  AtualizarVisibilidadeMultiCasos;
  AplicarTema;
  MarcarModificado(False);
  FStatusBar.SimpleText := 'Novo arquivo vazio iniciado.';
end;

procedure TFormPrincipal.MenuSalvarComoClick(Sender: TObject);
var
  SD: TSaveDialog;
  CaminhoAntigo: string;
begin
  SalvarDetalhesPinpointSeNecessario;
  SalvarLargurasColunasAtuais;
  CapturarGeometriaJanelaParaConfig;

  SD := TSaveDialog.Create(Self);
  try
    SD.Title := 'Salvar arquivo BFA como';
    SD.Filter := 'Arquivo BFA JSON (*.json)|*.json|Arquivo BFA Protegido (*.bfa)|*.bfa|Todos (*.*)|*.*';
    SD.DefaultExt := IfThen(Length(FSenhaAtual) > 0, 'bfa', 'json');
    if FCaminhoArquivo <> '' then
      SD.FileName := FCaminhoArquivo
    else
      SD.FileName := LowerCase(NomeBaseArquivoSugerido) + '.' + SD.DefaultExt;

    if not SD.Execute then Exit;

    CaminhoAntigo := FCaminhoArquivo;
    FCaminhoArquivo := SD.FileName;
    try
      SalvarDocumento(FDoc, FCaminhoArquivo, FSenhaAtual);
      SalvarPreferenciasLocais(FDoc.Configuracoes);
      MarcarModificado(False);
      FStatusBar.SimpleText := 'Arquivo salvo em: ' + FCaminhoArquivo;
    except
      on E: Exception do
      begin
        FCaminhoArquivo := CaminhoAntigo;
        ShowMessage('Erro ao salvar arquivo: ' + E.Message);
      end;
    end;
  finally
    SD.Free;
  end;
end;

procedure TFormPrincipal.MenuSairClick(Sender: TObject);
begin
  Close;
end;

procedure TFormPrincipal.MenuToggleTelaCheiaClick(Sender: TObject);
begin
  AlternarTelaCheia;
end;

procedure TFormPrincipal.MenuToggleCadernoClick(Sender: TObject);
begin
  FDoc.Configuracoes.CadernoAberto := not FDoc.Configuracoes.CadernoAberto;
  AtualizarVisibilidadeCaderno;
  SalvarPreferenciasLocais(FDoc.Configuracoes);
  MarcarModificado(True);
end;

procedure TFormPrincipal.MenuToggleAnalisesClick(Sender: TObject);
begin
  FDoc.Configuracoes.AnalisesAberto := not FDoc.Configuracoes.AnalisesAberto;
  AtualizarVisibilidadeAnalises;
  SalvarPreferenciasLocais(FDoc.Configuracoes);
  MarcarModificado(True);
end;

procedure TFormPrincipal.MenuToggleSimbolosClick(Sender: TObject);
begin
  FDoc.Configuracoes.MostrarBarraSimbolos := not FDoc.Configuracoes.MostrarBarraSimbolos;
  AtualizarVisibilidadeBarraSimbolos;
  SalvarPreferenciasLocais(FDoc.Configuracoes);
  MarcarModificado(True);
end;

procedure TFormPrincipal.MenuFonteItemClick(Sender: TObject);
begin
  if not (Sender is TMenuItem) then Exit;
  FDoc.Configuracoes.TamanhoFonte := TMenuItem(Sender).Tag;
  AplicarTamanhoFonte;
  SalvarPreferenciasLocais(FDoc.Configuracoes);
  MarcarModificado(True);
end;

type
  TAjudaCopiarHelper = class
  public
    Simbolo: string;
    LblFeedback: TLabel;
    procedure CopiarClick(Sender: TObject);
  end;

procedure TAjudaCopiarHelper.CopiarClick(Sender: TObject);
begin
  Clipboard.AsText := Simbolo;
  if LblFeedback <> nil then
    LblFeedback.Caption := Format('Símbolo "%s" copiado para a área de transferência.', [Simbolo]);
end;

procedure TFormPrincipal.AbrirDialogoAjuda(SecaoInicial: Integer);
type
  TSimboloDesc = record
    Simbolo: string;
    Nome: string;
    Significado: string;
    Exemplo: string;
  end;
const
  DESC_SIMBOLOS: array[0..13] of TSimboloDesc = (
    (Simbolo: '→';   Nome: 'Leva a / Produz';
     Significado: 'Liga antecedente, resposta e consequência, ou uma consequência ao antecedente de outra linha.';
     Exemplo: 'Ex.: "Recebe tarefa (A) → Fecha o documento (R)"'),
    (Simbolo: '←';   Nome: 'É produzido por';
     Significado: 'Mesma relação de contingência lida no sentido inverso (efeito ← causa).';
     Exemplo: 'Ex.: "Alívio imediato (C) ← Evitar chamada (R)"'),
    (Simbolo: '↔';   Nome: 'Mão dupla / Influência mútua';
     Significado: 'Indica dois eventos ou respostas que se influenciam mutuamente ao longo do tempo.';
     Exemplo: 'Ex.: "Isolamento ↔ Humor deprimido"'),
    (Simbolo: '⇒';   Nome: 'Implica / Efeito de longo prazo';
     Significado: 'Indica consequência ou implicação molar que aparece depois de muito tempo.';
     Exemplo: 'Ex.: "Esquiva recorrente ⇒ Perda de repertório social"'),
    (Simbolo: '↑';   Nome: 'Aumento';
     Significado: 'Indica aumento de frequência, duração ou intensidade do comportamento.';
     Exemplo: 'Ex.: "↑ frequência de pedidos de ajuda"'),
    (Simbolo: '↓';   Nome: 'Diminuição';
     Significado: 'Indica diminuição de frequência, duração ou intensidade do comportamento.';
     Exemplo: 'Ex.: "↓ aproximação de colegas"'),
    (Simbolo: 'Sᴰ';  Nome: 'Estímulo discriminativo';
     Significado: 'Sinaliza que uma resposta será seguida por uma consequência específica naquele contexto.';
     Exemplo: 'Ex.: "Pedido do chefe (Sᴰ) → Executar tarefa"'),
    (Simbolo: 'S^Δ'; Nome: 'Estímulo delta';
     Significado: 'Sinaliza que a resposta não será seguida da consequência mantenedora naquele contexto.';
     Exemplo: 'Ex.: "Porta fechada (S^Δ) → Não insistir"'),
    (Simbolo: 'Sᴿ⁺'; Nome: 'Reforço positivo';
     Significado: 'Consequência que aumenta a probabilidade futura da resposta por acrescentar algo.';
     Exemplo: 'Ex.: "Elogio ou aplauso após apresentar"'),
    (Simbolo: 'Sᴿ⁻'; Nome: 'Reforço negativo';
     Significado: 'Consequência que aumenta a probabilidade futura da resposta por remover ou evitar algo aversivo.';
     Exemplo: 'Ex.: "Fuga de uma tarefa que causa ansiedade"'),
    (Simbolo: 'Sᴾ⁺'; Nome: 'Punição positiva';
     Significado: 'Consequência que diminui a probabilidade futura da resposta por acrescentar algo aversivo.';
     Exemplo: 'Ex.: "Bronca imediata após atrasar"'),
    (Simbolo: 'Sᴾ⁻'; Nome: 'Punição negativa';
     Significado: 'Consequência que diminui a probabilidade futura da resposta por remover algo desejável.';
     Exemplo: 'Ex.: "Perda do celular após desobedecer"'),
    (Simbolo: '∅';   Nome: 'Extinção';
     Significado: 'Ausência da consequência que mantinha a resposta, fazendo sua frequência cair com o tempo.';
     Exemplo: 'Ex.: "Sem atenção diante de birra (∅)"'),
    (Simbolo: 'Δ';   Nome: 'Diferença ou mudança';
     Significado: 'Marcador de diferença ou mudança de condição/estímulo (ex.: S^Δ).';
     Exemplo: 'Ex.: "Δ de contexto entre sessões"')
  );
var
  Dlg: TForm;
  PC: TPageControl;
  TabUso, TabEx, TabSimb, TabFmt, TabAtalhos, TabSobre: TTabSheet;
  MemUso, MemEx, MemFmt, MemAtalhos: TMemo;
  ScrollSimb: TScrollBox;
  PnlSimbInfo, PnlSimbRow, PnlSobre, PnlRodape: TPanel;
  LblSimbNota, LblSimbSym, LblSimbTxt, LblFeedback, LblTit, LblVer, LblDesc: TLabel;
  BtnCopiar: TBotaoPlano;
  BtnAbrirEx, BtnFechar: TButton;
  ImgIcone: TImage;
  Res: TLResource;
  MS: TMemoryStream;
  CaminhoFmt: string;
  Helpers: TList;
  H: TAjudaCopiarHelper;
  I, YCur: Integer;
begin
  Dlg := TForm.CreateNew(Self);
  Helpers := TList.Create;
  try
    Dlg.Caption := 'Ajuda — BFA v' + VERSAO_APP_BFA;
    Dlg.Position := poMainFormCenter;
    Dlg.Width := 780;
    Dlg.Height := 590;

    PnlRodape := TPanel.Create(Dlg);
    PnlRodape.Parent := Dlg;
    PnlRodape.Align := alBottom;
    PnlRodape.Height := 48;
    PnlRodape.BevelOuter := bvNone;

    LblFeedback := TLabel.Create(PnlRodape);
    LblFeedback.Parent := PnlRodape;
    LblFeedback.Align := alClient;
    LblFeedback.Layout := tlCenter;
    LblFeedback.BorderSpacing.Left := 14;
    LblFeedback.Caption := 'Dica: pressione F1 na barra de símbolos para abrir direto na aba de Símbolos.';

    BtnFechar := TButton.Create(PnlRodape);
    BtnFechar.Parent := PnlRodape;
    BtnFechar.Align := alRight;
    BtnFechar.Width := 104;
    BtnFechar.BorderSpacing.Around := 8;
    BtnFechar.Caption := 'Fechar';
    BtnFechar.ModalResult := mrOk;
    BtnFechar.Default := True;
    BtnFechar.Cancel := True;

    PC := TPageControl.Create(Dlg);
    PC.Parent := Dlg;
    PC.Align := alClient;
    PC.BorderSpacing.Around := 8;

    // 1. Como usar
    TabUso := TTabSheet.Create(PC);
    TabUso.PageControl := PC;
    TabUso.Caption := 'Como usar';

    MemUso := TMemo.Create(TabUso);
    MemUso.Parent := TabUso;
    MemUso.Align := alClient;
    MemUso.BorderSpacing.Around := 10;
    MemUso.ReadOnly := True;
    MemUso.WordWrap := True;
    MemUso.ScrollBars := ssAutoVertical;
    MemUso.Lines.Add('GUIA DE USO — BFA (Análise Funcional do Comportamento) v' + VERSAO_APP_BFA);
    MemUso.Lines.Add('');
    MemUso.Lines.Add('1. UM ARQUIVO POR CASO E COMPORTAMENTOS-ALVO');
    MemUso.Lines.Add('• Cada arquivo representa um caso clínico e inicia vazio, sem dados de exemplo.');
    MemUso.Lines.Add('• Arquivos antigos com múltiplos casos continuam abrindo normalmente (o seletor de caso aparece quando há mais de um caso).');
    MemUso.Lines.Add('• Em "Caso → Editar caso...", defina código e observações gerais.');
    MemUso.Lines.Add('• Em "Caso → Comportamentos..." (ou "+ Novo comportamento…" na edição de linha), cadastre comportamentos-alvo com definição operacional e cor.');
    MemUso.Lines.Add('');
    MemUso.Lines.Add('2. TABELA E GRAFO SINCRONIZADOS');
    MemUso.Lines.Add('• Tabela e Grafo compartilham o mesmo formulário de edição e o mesmo modelo em tempo real.');
    MemUso.Lines.Add('• As colunas "#" e "Data" permanecem congeladas à esquerda durante a rolagem horizontal.');
    MemUso.Lines.Add('');
    MemUso.Lines.Add('3. GRAFO INTERATIVO E SETAS FLEXÍVEIS');
    MemUso.Lines.Add('• Criar linha no grafo: botão "+ Linha", duplo clique no fundo ou botão direito ("Nova linha aqui").');
    MemUso.Lines.Add('• Setas: passe o mouse sobre um nó para ver os pontos de conexão nas 4 bordas e arraste até outro nó.');
    MemUso.Lines.Add('• Setas flexíveis: clique em uma seta para mostrar as alças; arraste a alça central para criar dobras, dê duplo clique numa alça para remover ou duplo clique na seta ("Trajeto auto") para voltar ao roteamento automático.');
    MemUso.Lines.Add('• Alterne entre curvas suaves e trajeto ortogonal na barra do grafo ou no menu de contexto da seta ("Trazer seta para frente", "Enviar para trás", "Editar rótulo, cor e espessura…").');
    MemUso.Lines.Add('');
    MemUso.Lines.Add('4. PAINÉIS RETRÁTEIS, TELA CHEIA E TEMA');
    MemUso.Lines.Add('• Caderno de Hipóteses (Ctrl+B) e Análises Descritivas (Ctrl+D) são retráteis e redimensionáveis.');
    MemUso.Lines.Add('• Tela Cheia (F11 / Esc) e alternância de tema claro/escuro em Exibir.');
    MemUso.SelStart := 0;

    // 2. Começando com o exemplo
    TabEx := TTabSheet.Create(PC);
    TabEx.PageControl := PC;
    TabEx.Caption := 'Começando com o exemplo';

    BtnAbrirEx := TButton.Create(TabEx);
    BtnAbrirEx.Parent := TabEx;
    BtnAbrirEx.Align := alTop;
    BtnAbrirEx.Height := 34;
    BtnAbrirEx.BorderSpacing.Around := 10;
    BtnAbrirEx.Caption := 'Abrir caso de exemplo (Relâmpago McQueen — fictício)…';
    BtnAbrirEx.ModalResult := mrYes;

    MemEx := TMemo.Create(TabEx);
    MemEx.Parent := TabEx;
    MemEx.Align := alClient;
    MemEx.BorderSpacing.Around := 10;
    MemEx.ReadOnly := True;
    MemEx.WordWrap := True;
    MemEx.ScrollBars := ssAutoVertical;
    MemEx.Lines.Add('COMEÇANDO COM O CASO DE EXEMPLO (FICTÍCIO)');
    MemEx.Lines.Add('');
    MemEx.Lines.Add('O BFA acompanha um caso de exemplo fictício em "Ajuda → Abrir caso de exemplo…" para demonstrar uma análise funcional completa em contexto clínico simulado.');
    MemEx.Lines.Add('');
    MemEx.Lines.Add('O que observar ao abrir o exemplo:');
    MemEx.Lines.Add('• 5 comportamentos-alvo com cores distintas (competitividade, recusa de ajuda, esquiva social, cooperação e aproximação social).');
    MemEx.Lines.Add('• 21 linhas organizadas por episódios/fases, com Antecedente (A), Resposta (R), Consequência (C), Função e Regras/Efeitos nas observações.');
    MemEx.Lines.Add('• Encadeamentos entre contingências ("liga-se a") visíveis no grafo, com desvio automático de nós.');
    MemEx.Lines.Add('• Notas no Caderno de Hipóteses separadas em Hipótese funcional (em teste), Pendência e Hipótese de tratamento (aberta).');
    MemEx.Lines.Add('• Marcações "Classificação a revisar: …" ilustrando que a classificação final é sempre responsabilidade do clínico.');
    MemEx.SelStart := 0;

    // 3. Símbolos da Análise do Comportamento
    TabSimb := TTabSheet.Create(PC);
    TabSimb.PageControl := PC;
    TabSimb.Caption := 'Símbolos da Análise do Comportamento';

    PnlSimbInfo := TPanel.Create(TabSimb);
    PnlSimbInfo.Parent := TabSimb;
    PnlSimbInfo.Align := alTop;
    PnlSimbInfo.AutoSize := True;
    PnlSimbInfo.BevelOuter := bvNone;

    LblSimbNota := TLabel.Create(PnlSimbInfo);
    LblSimbNota.Parent := PnlSimbInfo;
    LblSimbNota.Align := alTop;
    LblSimbNota.WordWrap := True;
    LblSimbNota.AutoSize := True;
    LblSimbNota.BorderSpacing.Around := 10;
    LblSimbNota.Caption :=
      'Nota clínica: a classificação final de cada contingência é responsabilidade do clínico. ' +
      'Operações Motivadoras: OE (Operação Estabelecedora) aumenta momentaneamente o valor reforçador/punitivo de uma consequência; ' +
      'OA (Operação Abolidora) diminui esse valor.';

    ScrollSimb := TScrollBox.Create(TabSimb);
    ScrollSimb.Parent := TabSimb;
    ScrollSimb.Align := alClient;
    ScrollSimb.BorderSpacing.Around := 8;
    ScrollSimb.VertScrollBar.Tracking := True;

    YCur := 6;
    for I := 0 to High(DESC_SIMBOLOS) do
    begin
      PnlSimbRow := TPanel.Create(ScrollSimb);
      PnlSimbRow.Parent := ScrollSimb;
      PnlSimbRow.SetBounds(6, YCur, 706, 62);
      PnlSimbRow.Anchors := [akLeft, akTop, akRight];
      PnlSimbRow.BevelOuter := bvNone;
      PnlSimbRow.BorderStyle := bsSingle;

      LblSimbSym := TLabel.Create(PnlSimbRow);
      LblSimbSym.Parent := PnlSimbRow;
      LblSimbSym.SetBounds(10, 12, 62, 36);
      LblSimbSym.Alignment := taCenter;
      LblSimbSym.Layout := tlCenter;
      LblSimbSym.Font.Style := [fsBold];
      LblSimbSym.Font.Size := 13;
      LblSimbSym.Caption := DESC_SIMBOLOS[I].Simbolo;

      LblSimbTxt := TLabel.Create(PnlSimbRow);
      LblSimbTxt.Parent := PnlSimbRow;
      LblSimbTxt.SetBounds(80, 6, 530, 50);
      LblSimbTxt.Anchors := [akLeft, akTop, akRight];
      LblSimbTxt.WordWrap := True;
      LblSimbTxt.Caption :=
        DESC_SIMBOLOS[I].Nome + ' — ' + DESC_SIMBOLOS[I].Significado + LineEnding +
        DESC_SIMBOLOS[I].Exemplo;

      H := TAjudaCopiarHelper.Create;
      H.Simbolo := DESC_SIMBOLOS[I].Simbolo;
      H.LblFeedback := LblFeedback;
      Helpers.Add(H);

      BtnCopiar := TBotaoPlano.Create(PnlSimbRow);
      BtnCopiar.Parent := PnlSimbRow;
      BtnCopiar.SetBounds(620, 16, 74, 30);
      BtnCopiar.Anchors := [akTop, akRight];
      BtnCopiar.Caption := 'Copiar';
      BtnCopiar.OnClick := @H.CopiarClick;

      Inc(YCur, 68);
    end;

    // 4. Formato do arquivo
    TabFmt := TTabSheet.Create(PC);
    TabFmt.PageControl := PC;
    TabFmt.Caption := 'Formato do arquivo';

    MemFmt := TMemo.Create(TabFmt);
    MemFmt.Parent := TabFmt;
    MemFmt.Align := alClient;
    MemFmt.BorderSpacing.Around := 10;
    MemFmt.ReadOnly := True;
    MemFmt.WordWrap := True;
    MemFmt.ScrollBars := ssAutoVertical;
    CaminhoFmt := ExtractFilePath(ParamStr(0)) + 'FORMATO.md';
    if not FileExists(CaminhoFmt) then CaminhoFmt := 'FORMATO.md';
    if FileExists(CaminhoFmt) then
      MemFmt.Lines.LoadFromFile(CaminhoFmt)
    else
    begin
      MemFmt.Lines.Add('FORMATO DE ARQUIVO — BFA v' + VERSAO_APP_BFA);
      MemFmt.Lines.Add('');
      MemFmt.Lines.Add('• Sem senha: JSON UTF-8 indentado sem BOM, com gravação atômica (.tmp) e backups (.bak1 a .bak5).');
      MemFmt.Lines.Add('• Retrocompatibilidade total: arquivos antigos abrem sem perda; campos novos ("ligacoes", "roteamento_ortogonal", etc.) são opcionais.');
      MemFmt.Lines.Add('• Posições do grafo usam "linha_id": "<id>" no modo Cartões e "<id>#A", "<id>#R", "<id>#C" no modo Solto.');
      MemFmt.Lines.Add('• Com senha: envelope autenticado ACENC001 (Argon2id + XChaCha20-Poly1305 via libsodium).');
    end;
    MemFmt.SelStart := 0;

    // 5. Atalhos
    TabAtalhos := TTabSheet.Create(PC);
    TabAtalhos.PageControl := PC;
    TabAtalhos.Caption := 'Atalhos';

    MemAtalhos := TMemo.Create(TabAtalhos);
    MemAtalhos.Parent := TabAtalhos;
    MemAtalhos.Align := alClient;
    MemAtalhos.BorderSpacing.Around := 10;
    MemAtalhos.ReadOnly := True;
    MemAtalhos.WordWrap := True;
    MemAtalhos.ScrollBars := ssAutoVertical;
    MemAtalhos.Lines.Add('ATALHOS DE TECLADO — BFA v' + VERSAO_APP_BFA);
    MemAtalhos.Lines.Add('');
    MemAtalhos.Lines.Add('• Ctrl+N : Novo arquivo vazio');
    MemAtalhos.Lines.Add('• Ctrl+O : Abrir arquivo');
    MemAtalhos.Lines.Add('• Ctrl+S : Salvar');
    MemAtalhos.Lines.Add('• Ctrl+Shift+S : Salvar como...');
    MemAtalhos.Lines.Add('• Ctrl+B : Mostrar / recolher Caderno de Hipóteses');
    MemAtalhos.Lines.Add('• Ctrl+D : Mostrar / recolher Análises Descritivas');
    MemAtalhos.Lines.Add('• Ctrl+Z / Ctrl+Y (ou Ctrl+Shift+Z) : Desfazer / Refazer no grafo');
    MemAtalhos.Lines.Add('• Delete : Excluir nó ou seta selecionada no grafo');
    MemAtalhos.Lines.Add('• F11 : Alternar Tela Cheia');
    MemAtalhos.Lines.Add('• Esc : Sair da Tela Cheia / Cancelar ligação em andamento');
    MemAtalhos.Lines.Add('• F1 : Abrir Ajuda (abre direto em Símbolos se o foco estiver na barra de símbolos)');
    MemAtalhos.Lines.Add('• Alt+A / Alt+C / Alt+X / Alt+E / Alt+J : Abrir menus Arquivo, Caso, Exportar, Exibir e Ajuda');
    MemAtalhos.SelStart := 0;

    // 6. Sobre (sem nomes de autores nem créditos de exemplo)
    TabSobre := TTabSheet.Create(PC);
    TabSobre.PageControl := PC;
    TabSobre.Caption := 'Sobre';

    PnlSobre := TPanel.Create(TabSobre);
    PnlSobre.Parent := TabSobre;
    PnlSobre.Align := alClient;
    PnlSobre.BevelOuter := bvNone;

    ImgIcone := TImage.Create(PnlSobre);
    ImgIcone.Parent := PnlSobre;
    ImgIcone.SetBounds(24, 24, 72, 72);
    ImgIcone.Stretch := True;
    ImgIcone.Proportional := True;
    Res := LazarusResources.Find('BFA_ICON_72');
    if Res <> nil then
    begin
      MS := TMemoryStream.Create;
      try
        if Length(Res.Value) > 0 then
        begin
          MS.WriteBuffer(Res.Value[1], Length(Res.Value));
          MS.Position := 0;
          ImgIcone.Picture.PNG.LoadFromStream(MS);
        end;
      finally
        MS.Free;
      end;
    end;

    LblTit := TLabel.Create(PnlSobre);
    LblTit.Parent := PnlSobre;
    LblTit.Caption := 'BFA — Análise Funcional do Comportamento';
    LblTit.Font.Style := [fsBold];
    LblTit.SetBounds(112, 26, 580, 26);

    LblVer := TLabel.Create(PnlSobre);
    LblVer.Parent := PnlSobre;
    LblVer.Caption := 'Versão ' + VERSAO_APP_BFA + '  •  100% offline (atualizações somente sob demanda)';
    LblVer.SetBounds(112, 54, 580, 20);

    LblDesc := TLabel.Create(PnlSobre);
    LblDesc.Parent := PnlSobre;
    LblDesc.WordWrap := True;
    LblDesc.SetBounds(24, 118, 680, 220);
    LblDesc.Caption :=
      'O BFA é uma ferramenta clínica nativa para registro, visualização e análise de contingências tríplices ' +
      '(Antecedente → Resposta → Consequência) em análises funcionais extensas.' + LineEnding + LineEnding +
      'Principais recursos:' + LineEnding +
      '• Tabela sincronizada com colunas congeladas e edição unificada com o grafo.' + LineEnding +
      '• Grafo interativo nos modos Cartões e Solto (A → R → C), com setas flexíveis, desvio automático de nós, pontos de dobra manuais, zoom e desfazer/refazer.' + LineEnding +
      '• Painéis retráteis de Análises Descritivas, Caderno de Hipóteses, Pinpoints/OBM e Quadro Branco independente.' + LineEnding +
      '• Exportação para CSV, SVG, PNG, JPG, PDF, Markdown e Word (.docx), além de criptografia opcional com senha.';

    with TButton.Create(PnlSobre) do
    begin
      Parent := PnlSobre;
      Caption := 'Verificar atualizações…';
      ModalResult := mrRetry;
      SetBounds(24, 348, 190, 32);
    end;

    PC.ActivePageIndex := EnsureRange(SecaoInicial, 0, PC.PageCount - 1);
    AplicarTemaEmDialogo(Dlg);
    LblTit.Font.Size := Font.Size + 3;

    case Dlg.ShowModal of
      mrYes: MenuAbrirExemploClick(nil);
      mrRetry: MenuVerificarAtualizacoesClick(nil);
    end;
  finally
    for I := 0 to Helpers.Count - 1 do
      TObject(Helpers[I]).Free;
    Helpers.Free;
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.MenuComoUsarClick(Sender: TObject);
begin
  AbrirDialogoAjuda(0);
end;

procedure TFormPrincipal.MenuAbrirExemploClick(Sender: TObject);
var
  CaminhoEx: string;
  NovoDoc: TDocumentoAC;
begin
  if not ConfirmarDescartarAlteracoes then Exit;

  CaminhoEx := ExtractFilePath(ParamStr(0)) + 'examples' + PathDelim + 'exemplo-mcqueen.json';
  if not FileExists(CaminhoEx) then
    CaminhoEx := 'examples' + PathDelim + 'exemplo-mcqueen.json';
  if not FileExists(CaminhoEx) then
    CaminhoEx := GetCurrentDir + PathDelim + 'examples' + PathDelim + 'exemplo-mcqueen.json';

  if not FileExists(CaminhoEx) then
  begin
    AvisarNaTela('Caso de exemplo não encontrado',
      'Não foi possível localizar o arquivo de exemplo "examples/exemplo-mcqueen.json".' + LineEnding +
      'Verifique se a pasta "examples" acompanha o executável.');
    Exit;
  end;

  try
    NovoDoc := CarregarDocumento(CaminhoEx, '');
  except
    on E: Exception do
    begin
      AvisarNaTela('Erro ao abrir exemplo',
        'Não foi possível carregar o caso de exemplo:' + LineEnding + E.Message);
      Exit;
    end;
  end;

  SalvarLargurasColunasAtuais;
  CapturarGeometriaJanelaParaConfig;
  NovoDoc.Configuracoes.CopiarPreferenciasDe(FDoc.Configuracoes);
  if NovoDoc.Casos.Count > 0 then
    NovoDoc.Configuracoes.UltimoCasoId := NovoDoc.Casos[0].Id;

  FCasoAtual := nil;
  FreeAndNil(FDoc);
  FDoc := NovoDoc;
  FCaminhoArquivo := '';
  FSenhaAtual := '';

  ResetarEstadoTrocaDocumento;
  if FDoc.Casos.Count > 0 then
    SelecionarCasoAtual(FDoc.Casos[0])
  else
    SelecionarCasoAtual(nil);
  AplicarLargurasColunasSalvas;
  AplicarTamanhoFonte;
  AtualizarVisibilidadeCaderno;
  AtualizarVisibilidadeAnalises;
  AtualizarVisibilidadeBarraSimbolos;
  AtualizarVisibilidadeMultiCasos;
  AplicarTema;
  FPages.ActivePage := FTabGrafo;
  if (FCasoAtual <> nil) and (FCasoAtual.PosicoesGrafo.Count = 0) then
    FGrafo.OrganizarEmCamadas;
  FGrafo.ModoOrganizacao := mogLivre;
  FGrafo.LimparUndoRedo;
  AtualizarEstadoBotoesGrafo;
  MarcarModificado(False);
  FStatusBar.SimpleText := 'Caso de exemplo fictício carregado (sem alterações no disco).';
end;

procedure TFormPrincipal.MenuSimbolosClick(Sender: TObject);
begin
  AbrirDialogoAjuda(2);
end;

procedure TFormPrincipal.MenuAtalhosClick(Sender: TObject);
begin
  AbrirDialogoAjuda(4);
end;

procedure TFormPrincipal.MenuSobreClick(Sender: TObject);
begin
  AbrirDialogoAjuda(5);
end;

procedure TFormPrincipal.MenuVerificarAtualizacoesClick(Sender: TObject);
begin
  if FVerificandoAtualizacao then
  begin
    FStatusBar.SimpleText := 'Já existe uma verificação de atualizações em andamento…';
    Exit;
  end;

  FVerificandoAtualizacao := True;
  if FMnuAjudaAtualizacoes <> nil then
    FMnuAjudaAtualizacoes.Enabled := False;
  FStatusBar.SimpleText := 'Verificando atualizações no GitHub…';

  FThreadAtualizacao := TThreadVerificarAtualizacao.Create(
    VERSAO_APP_BFA, @AoConcluirVerificacaoAtualizacao);
end;

procedure TFormPrincipal.AoConcluirVerificacaoAtualizacao(const Res: TResultadoAtualizacao);
begin
  FThreadAtualizacao := nil;
  FVerificandoAtualizacao := False;
  if FMnuAjudaAtualizacoes <> nil then
    FMnuAjudaAtualizacoes.Enabled := True;

  case Res.Status of
    saDisponivel:
      begin
        FStatusBar.SimpleText := 'Nova atualização disponível: ' + Res.VersaoRemota;
        ExibirDialogoNovaAtualizacao(Res);
      end;
    saAtualizado:
      begin
        FStatusBar.SimpleText := 'BFA atualizado (v' + VERSAO_APP_BFA + ').';
        AvisarNaTela('BFA atualizado',
          'Você já está usando a versão mais recente do BFA (v' + VERSAO_APP_BFA + ').');
      end;
    saSemRelease:
      begin
        FStatusBar.SimpleText := 'Nenhuma release publicada encontrada.';
        AvisarNaTela('Verificação de atualizações',
          Res.MensagemErro + LineEnding + LineEnding +
          'Versão instalada: v' + VERSAO_APP_BFA + '.');
      end;
    saErroRede, saErroResposta:
      begin
        FStatusBar.SimpleText := 'Não foi possível verificar atualizações.';
        AvisarNaTela('Não foi possível verificar atualizações',
          Res.MensagemErro + LineEnding + LineEnding +
          'O BFA continua funcionando normalmente no modo offline.');
      end;
  end;
end;

procedure TFormPrincipal.ExibirDialogoNovaAtualizacao(const Res: TResultadoAtualizacao);
var
  Dlg: TForm;
  LblTit, LblVer, LblNotas, LblAviso: TLabel;
  MemNotas: TMemo;
  BtnAbrir, BtnFechar: TButton;
  TextoNotas: string;
begin
  Dlg := TForm.CreateNew(Self);
  try
    Dlg.Caption := 'Atualização disponível — BFA';
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 540;
    Dlg.ClientHeight := 410;

    LblTit := TLabel.Create(Dlg);
    LblTit.Parent := Dlg;
    LblTit.Caption := 'Uma nova versão do BFA está disponível!';
    LblTit.Font.Style := [fsBold];
    LblTit.SetBounds(20, 16, 500, 24);

    LblVer := TLabel.Create(Dlg);
    LblVer.Parent := Dlg;
    LblVer.Caption := Format('Versão instalada: v%s   →   Nova versão: %s',
      [NormalizarVersao(Res.VersaoAtual), Res.VersaoRemota]);
    LblVer.SetBounds(20, 44, 500, 20);

    LblNotas := TLabel.Create(Dlg);
    LblNotas.Parent := Dlg;
    LblNotas.Caption := 'Novidades desta versão:';
    LblNotas.SetBounds(20, 76, 500, 20);

    MemNotas := TMemo.Create(Dlg);
    MemNotas.Parent := Dlg;
    MemNotas.ReadOnly := True;
    MemNotas.ScrollBars := ssVertical;
    MemNotas.WordWrap := True;
    MemNotas.SetBounds(20, 98, 500, 212);
    TextoNotas := Trim(Res.Notas);
    if TextoNotas = '' then
      TextoNotas := '(Sem notas de lançamento informadas.)';
    MemNotas.Lines.Text := TextoNotas;
    MemNotas.SelStart := 0;

    LblAviso := TLabel.Create(Dlg);
    LblAviso.Parent := Dlg;
    LblAviso.WordWrap := True;
    LblAviso.Caption :=
      'Por segurança, o BFA não baixa nem instala arquivos automaticamente. ' +
      'Abra a página oficial no navegador para conferir e baixar a nova versão.';
    LblAviso.SetBounds(20, 320, 500, 36);

    BtnAbrir := TButton.Create(Dlg);
    BtnAbrir.Parent := Dlg;
    BtnAbrir.Caption := 'Abrir página no navegador';
    BtnAbrir.ModalResult := mrYes;
    BtnAbrir.Default := True;
    BtnAbrir.SetBounds(230, 366, 194, 32);

    BtnFechar := TButton.Create(Dlg);
    BtnFechar.Parent := Dlg;
    BtnFechar.Caption := 'Fechar';
    BtnFechar.ModalResult := mrCancel;
    BtnFechar.Cancel := True;
    BtnFechar.SetBounds(432, 366, 88, 32);

    AplicarTemaEmDialogo(Dlg);
    LblTit.Font.Size := Font.Size + 2;

    if Dlg.ShowModal = mrYes then
    begin
      if not OpenURL(Res.UrlHtml) then
        AvisarNaTela('Abrir navegador',
          'Não foi possível abrir o navegador automaticamente.' + LineEnding +
          'Acesse manualmente: ' + Res.UrlHtml);
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.MenuFormatoClick(Sender: TObject);
begin
  AbrirDialogoAjuda(3);
end;

procedure TFormPrincipal.CboCasosChange(Sender: TObject);
begin
  if FAtualizandoUI then Exit;
  if (FCboCasos.ItemIndex >= 0) and (FCboCasos.Items.Objects[FCboCasos.ItemIndex] is TCaso) then
    SelecionarCasoAtual(TCaso(FCboCasos.Items.Objects[FCboCasos.ItemIndex]));
end;

function TFormPrincipal.AbrirDialogoCaso(var Codigo, Obs: string; const Titulo: string): Boolean;
var
  Dlg: TForm;
  LblCod, LblObs: TLabel;
  EdtCod: TEdit;
  MemObs: TMemo;
  BtnOk, BtnCan: TButton;
begin
  Result := False;
  Dlg := TForm.CreateNew(Self);
  try
    Dlg.Caption := Titulo;
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 460;
    Dlg.ClientHeight := 256;

    LblCod := TLabel.Create(Dlg);
    LblCod.Parent := Dlg;
    LblCod.Caption := 'Código / Identificador do Caso:';
    LblCod.SetBounds(16, 14, 320, 20);

    EdtCod := TEdit.Create(Dlg);
    EdtCod.Parent := Dlg;
    EdtCod.Text := Codigo;
    EdtCod.SetBounds(16, 38, 428, 28);
    EdtCod.TabOrder := 0;

    LblObs := TLabel.Create(Dlg);
    LblObs.Parent := Dlg;
    LblObs.Caption := 'Observações gerais do caso:';
    LblObs.SetBounds(16, 76, 320, 20);

    MemObs := TMemo.Create(Dlg);
    MemObs.Parent := Dlg;
    MemObs.Text := Obs;
    MemObs.SetBounds(16, 100, 428, 102);
    MemObs.ScrollBars := ssAutoVertical;
    MemObs.TabOrder := 1;

    BtnOk := TButton.Create(Dlg);
    BtnOk.Parent := Dlg;
    BtnOk.Caption := 'Salvar';
    BtnOk.ModalResult := mrOk;
    BtnOk.Default := True;
    BtnOk.SetBounds(264, 214, 86, 30);
    BtnOk.TabOrder := 2;

    BtnCan := TButton.Create(Dlg);
    BtnCan.Parent := Dlg;
    BtnCan.Caption := 'Cancelar';
    BtnCan.ModalResult := mrCancel;
    BtnCan.Cancel := True;
    BtnCan.SetBounds(358, 214, 86, 30);
    BtnCan.TabOrder := 3;

    AplicarTemaEmDialogo(Dlg);
    if Dlg.ShowModal = mrOk then
    begin
      Codigo := Trim(EdtCod.Text);
      Obs := MemObs.Text;
      Result := True;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.BtnNovoCasoClick(Sender: TObject);
var
  Cod, Obs: string;
  NovoCaso: TCaso;
begin
  Cod := Format('CASO-%.3d', [FDoc.Casos.Count + 1]);
  Obs := '';
  if AbrirDialogoCaso(Cod, Obs, 'Novo Caso') then
  begin
    NovoCaso := TCaso.Create;
    NovoCaso.Codigo := Cod;
    NovoCaso.Observacoes := Obs;
    FDoc.Casos.Add(NovoCaso);
    SelecionarCasoAtual(NovoCaso);
    MarcarModificado(True);
  end;
end;

procedure TFormPrincipal.BtnEditarCasoClick(Sender: TObject);
var
  Cod, Obs: string;
begin
  if FCasoAtual = nil then Exit;
  Cod := FCasoAtual.Codigo;
  Obs := FCasoAtual.Observacoes;
  if AbrirDialogoCaso(Cod, Obs, 'Editar Caso') then
  begin
    FCasoAtual.Codigo := Cod;
    FCasoAtual.Observacoes := Obs;
    CarregarCasosCombo;
    AtualizarAnalises;
    MarcarModificado(True);
  end;
end;

procedure TFormPrincipal.BtnMesclarClick(Sender: TObject);
var
  OD: TOpenDialog;
  SenhaArq: UTF8String;
  DocOrigem: TDocumentoAC;
  Substituir: Boolean;
  Qtd, Resp: Integer;
begin
  OD := TOpenDialog.Create(Self);
  try
    OD.Title := 'Selecionar arquivo para mesclar casos';
    OD.Filter := 'Arquivos BFA (*.json;*.bfa;*.ac)|*.json;*.bfa;*.ac|Todos os arquivos (*.*)|*.*';
    if not OD.Execute then Exit;

    SenhaArq := '';
    if ArquivoEstaCriptografado(OD.FileName) then
    begin
      if not CriptoDisponivel then
      begin
        ShowMessage('Este arquivo está protegido por senha, mas a biblioteca libsodium não foi encontrada nesta máquina.');
        Exit;
      end;
      if not PedirSenhaModal('Arquivo Protegido',
        'Informe a senha do arquivo a mesclar:', False, SenhaArq) then
        Exit;
    end;

    try
      DocOrigem := CarregarDocumento(OD.FileName, SenhaArq);
    except
      on E: Exception do
      begin
        MessageDlg('Erro ao abrir arquivo para mesclagem',
          'Não foi possível ler o arquivo selecionado:' + LineEnding + E.Message + LineEnding + LineEnding +
          'Os dados do caso atual não foram alterados.',
          mtError, [mbOK], 0);
        Exit;
      end;
    end;

    try
      Resp := MessageDlg(
        'Mesclar Casos',
        'Caso existam casos com o mesmo ID, deseja substituir os existentes pelos do arquivo importado?',
        mtConfirmation,
        [mbYes, mbNo, mbCancel],
        0
      );
      if Resp = mrCancel then Exit;
      Substituir := (Resp = mrYes);

      // Evita ponteiro pendente ou sobras de estado/filtros ao mesclar
      if (FCaminhoArquivo = '') and (not FModificado) and (FDoc.Casos.Count = 1) and
         (Trim(FDoc.Casos[0].Codigo) = '') and
         (FDoc.Casos[0].Comportamentos.Count = 0) and
         (FDoc.Casos[0].Linhas.Count = 0) and
         (FDoc.Casos[0].Notas.Count = 0) and
         (DocOrigem.Casos.Count > 0) then
      begin
        FCasoAtual := nil;
        FDoc.Casos.Clear;
      end;

      FCasoAtual := nil;
      Qtd := MesclarCasos(FDoc, DocOrigem, Substituir);
      if FDoc.Casos.Count = 0 then
        FDoc.Casos.Add(TCaso.Create);

      ResetarEstadoTrocaDocumento;
      FCasoAtual := FDoc.Casos[0];
      CarregarCasosCombo;
      SelecionarCasoAtual(FCasoAtual);
      AtualizarVisibilidadeMultiCasos;
      if Qtd > 0 then
        MarcarModificado(True);
      AvisarNaTela('Mesclagem Concluída',
        Format('Mesclagem concluída: %d caso(s) importado(s)/atualizado(s).', [Qtd]));
    finally
      DocOrigem.Free;
    end;
  finally
    OD.Free;
  end;
end;

type
  TCompDlgHelper = class
  public
    Caso: TCaso;
    Lst: TListBox;
    EdtNome: TEdit;
    MemDef: TMemo;
    CboStatus: TComboBox;
    ShpCor: TShape;
    CorAtual: TColor;
    Alterou: Boolean;
    procedure RecarregarLista(SelecionarId: string = '');
    procedure LstClick(Sender: TObject);
    procedure BtnCorClick(Sender: TObject);
    procedure BtnNovoClick(Sender: TObject);
    procedure BtnSalvarClick(Sender: TObject);
    procedure BtnExcluirClick(Sender: TObject);
  end;

procedure TCompDlgHelper.RecarregarLista(SelecionarId: string);
var
  I, Idx: Integer;
begin
  Lst.Items.Clear;
  Idx := -1;
  for I := 0 to Caso.Comportamentos.Count - 1 do
  begin
    Lst.Items.AddObject(
      Format('%s [%s]', [Caso.Comportamentos[I].Nome, Caso.Comportamentos[I].Status]),
      Caso.Comportamentos[I]
    );
    if Caso.Comportamentos[I].Id = SelecionarId then
      Idx := I;
  end;
  if (Idx < 0) and (Lst.Items.Count > 0) then Idx := 0;
  Lst.ItemIndex := Idx;
  LstClick(nil);
end;

procedure TCompDlgHelper.LstClick(Sender: TObject);
var
  C: TComportamento;
begin
  if (Lst.ItemIndex < 0) or (not (Lst.Items.Objects[Lst.ItemIndex] is TComportamento)) then
  begin
    EdtNome.Text := '';
    MemDef.Text := '';
    CboStatus.ItemIndex := 0;
    CorAtual := HexParaCor('#1D6FD8');
    ShpCor.Brush.Color := CorAtual;
    Exit;
  end;
  C := TComportamento(Lst.Items.Objects[Lst.ItemIndex]);
  EdtNome.Text := C.Nome;
  MemDef.Text := C.DefinicaoOperacional;
  CboStatus.ItemIndex := Max(0, CboStatus.Items.IndexOf(C.Status));
  CorAtual := HexParaCor(C.CorHex);
  ShpCor.Brush.Color := CorAtual;
end;

procedure TCompDlgHelper.BtnCorClick(Sender: TObject);
var
  CD: TColorDialog;
begin
  CD := TColorDialog.Create(nil);
  try
    CD.Color := CorAtual;
    if CD.Execute then
    begin
      CorAtual := CD.Color;
      ShpCor.Brush.Color := CorAtual;
    end;
  finally
    CD.Free;
  end;
end;

procedure TCompDlgHelper.BtnNovoClick(Sender: TObject);
var
  C: TComportamento;
begin
  C := TComportamento.Create;
  C.Nome := 'Novo comportamento ' + IntToStr(Caso.Comportamentos.Count + 1);
  C.DefinicaoOperacional := '';
  C.Status := 'ativo';
  C.CorHex := '#1D6FD8';
  Caso.Comportamentos.Add(C);
  Alterou := True;
  RecarregarLista(C.Id);
  EdtNome.SetFocus;
  EdtNome.SelectAll;
end;

procedure TCompDlgHelper.BtnSalvarClick(Sender: TObject);
var
  C: TComportamento;
begin
  if Trim(EdtNome.Text) = '' then
  begin
    ShowMessage('Informe o nome do comportamento-alvo.');
    Exit;
  end;

  if (Lst.ItemIndex >= 0) and (Lst.Items.Objects[Lst.ItemIndex] is TComportamento) then
    C := TComportamento(Lst.Items.Objects[Lst.ItemIndex])
  else
  begin
    C := TComportamento.Create;
    Caso.Comportamentos.Add(C);
  end;

  C.Nome := Trim(EdtNome.Text);
  C.DefinicaoOperacional := Trim(MemDef.Text);
  if CboStatus.ItemIndex >= 0 then
    C.Status := CboStatus.Items[CboStatus.ItemIndex]
  else
    C.Status := 'ativo';
  C.CorHex := CorParaHex(CorAtual);
  Alterou := True;
  RecarregarLista(C.Id);
end;

procedure TCompDlgHelper.BtnExcluirClick(Sender: TObject);
var
  C: TComportamento;
begin
  if (Lst.ItemIndex < 0) or (not (Lst.Items.Objects[Lst.ItemIndex] is TComportamento)) then Exit;
  C := TComportamento(Lst.Items.Objects[Lst.ItemIndex]);
  if MessageDlg('Excluir comportamento',
    'Deseja excluir o comportamento "' + C.Nome + '"? As linhas associadas ficarão sem comportamento atribuído.',
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    Caso.RemoverComportamentoPorId(C.Id);
    Alterou := True;
    RecarregarLista('');
  end;
end;

procedure TFormPrincipal.AbrirDialogoComportamentos;
var
  Dlg: TForm;
  H: TCompDlgHelper;
  LblLista, LblNome, LblDef, LblSt, LblCor: TLabel;
  BtnFechar: TButton;
begin
  if FCasoAtual = nil then Exit;

  Dlg := TForm.CreateNew(Self);
  H := TCompDlgHelper.Create;
  try
    H.Caso := FCasoAtual;
    H.Alterou := False;
    H.CorAtual := HexParaCor('#1D6FD8');

    Dlg.Caption := 'Comportamentos-Alvo — ' + FCasoAtual.Codigo;
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 690;
    Dlg.ClientHeight := 404;

    LblLista := TLabel.Create(Dlg);
    LblLista.Parent := Dlg;
    LblLista.Caption := 'Comportamentos cadastrados:';
    LblLista.SetBounds(16, 14, 240, 18);

    H.Lst := TListBox.Create(Dlg);
    H.Lst.Parent := Dlg;
    H.Lst.SetBounds(16, 36, 242, 300);
    H.Lst.OnClick := @H.LstClick;
    H.Lst.TabOrder := 0;

    LblNome := TLabel.Create(Dlg);
    LblNome.Parent := Dlg;
    LblNome.Caption := 'Nome do comportamento:';
    LblNome.SetBounds(274, 14, 240, 18);

    H.EdtNome := TEdit.Create(Dlg);
    H.EdtNome.Parent := Dlg;
    H.EdtNome.SetBounds(274, 36, 398, 28);
    H.EdtNome.TabOrder := 1;

    LblDef := TLabel.Create(Dlg);
    LblDef.Parent := Dlg;
    LblDef.Caption := 'Definição operacional:';
    LblDef.SetBounds(274, 74, 240, 18);

    H.MemDef := TMemo.Create(Dlg);
    H.MemDef.Parent := Dlg;
    H.MemDef.SetBounds(274, 96, 398, 120);
    H.MemDef.ScrollBars := ssAutoVertical;
    H.MemDef.TabOrder := 2;

    LblSt := TLabel.Create(Dlg);
    LblSt.Parent := Dlg;
    LblSt.Caption := 'Status:';
    LblSt.SetBounds(274, 226, 80, 18);

    H.CboStatus := TComboBox.Create(Dlg);
    H.CboStatus.Parent := Dlg;
    H.CboStatus.Style := csDropDownList;
    H.CboStatus.Items.Add('ativo');
    H.CboStatus.Items.Add('monitorando');
    H.CboStatus.Items.Add('encerrado');
    H.CboStatus.ItemIndex := 0;
    H.CboStatus.SetBounds(274, 248, 178, 28);
    H.CboStatus.TabOrder := 3;

    LblCor := TLabel.Create(Dlg);
    LblCor.Parent := Dlg;
    LblCor.Caption := 'Cor no grafo:';
    LblCor.SetBounds(470, 226, 120, 18);

    H.ShpCor := TShape.Create(Dlg);
    H.ShpCor.Parent := Dlg;
    H.ShpCor.Shape := stRoundRect;
    H.ShpCor.SetBounds(470, 248, 54, 28);
    H.ShpCor.Brush.Color := H.CorAtual;
    H.ShpCor.Pen.Color := $00777777;

    CriarBotaoModal(Dlg, 'Escolher Cor...', 532, 248, 140, 28, @H.BtnCorClick).TabOrder := 4;
    CriarBotaoModal(Dlg, '+ Novo', 16, 352, 82, 32, @H.BtnNovoClick).TabOrder := 5;
    CriarBotaoModal(Dlg, 'Excluir', 106, 352, 82, 32, @H.BtnExcluirClick).TabOrder := 6;
    CriarBotaoModal(Dlg, 'Salvar Alterações', 422, 352, 150, 32, @H.BtnSalvarClick).TabOrder := 7;

    BtnFechar := TButton.Create(Dlg);
    BtnFechar.Parent := Dlg;
    BtnFechar.Caption := 'Fechar';
    BtnFechar.ModalResult := mrOk;
    BtnFechar.Cancel := True;
    BtnFechar.SetBounds(580, 352, 92, 32);
    BtnFechar.TabOrder := 8;

    AplicarTemaEmDialogo(Dlg);
    H.RecarregarLista('');
    Dlg.ShowModal;

    if H.Alterou then
    begin
      MarcarModificado(True);
      AtualizarTudo;
    end;
  finally
    H.Free;
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.BtnComportamentosClick(Sender: TObject);
begin
  AbrirDialogoComportamentos;
end;

function TFormPrincipal.PedirSenhaModal(const Titulo, Instrucao: string; Confirmar: Boolean;
  out SenhaOut: UTF8String): Boolean;
var
  Dlg: TForm;
  Lbl, Lbl1, Lbl2: TLabel;
  Edt1, Edt2: TEdit;
  BtnOk, BtnCan: TButton;
begin
  Result := False;
  SenhaOut := '';
  Dlg := TForm.CreateNew(Self);
  try
    Dlg.Caption := Titulo;
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 420;
    if Confirmar then Dlg.ClientHeight := 228 else Dlg.ClientHeight := 172;

    Lbl := TLabel.Create(Dlg);
    Lbl.Parent := Dlg;
    Lbl.Caption := Instrucao;
    Lbl.WordWrap := True;
    Lbl.SetBounds(16, 12, 388, 38);

    Lbl1 := TLabel.Create(Dlg);
    Lbl1.Parent := Dlg;
    Lbl1.Caption := 'Senha:';
    Lbl1.SetBounds(16, 56, 120, 18);

    Edt1 := TEdit.Create(Dlg);
    Edt1.Parent := Dlg;
    Edt1.PasswordChar := '*';
    Edt1.SetBounds(16, 76, 388, 28);
    Edt1.TabOrder := 0;

    Edt2 := nil;
    if Confirmar then
    begin
      Lbl2 := TLabel.Create(Dlg);
      Lbl2.Parent := Dlg;
      Lbl2.Caption := 'Confirmar senha (deixe ambos vazios para remover senha):';
      Lbl2.SetBounds(16, 112, 388, 18);

      Edt2 := TEdit.Create(Dlg);
      Edt2.Parent := Dlg;
      Edt2.PasswordChar := '*';
      Edt2.SetBounds(16, 132, 388, 28);
      Edt2.TabOrder := 1;
    end;

    BtnOk := TButton.Create(Dlg);
    BtnOk.Parent := Dlg;
    BtnOk.Caption := 'OK';
    BtnOk.ModalResult := mrOk;
    BtnOk.Default := True;
    BtnOk.SetBounds(224, Dlg.ClientHeight - 44, 86, 30);

    BtnCan := TButton.Create(Dlg);
    BtnCan.Parent := Dlg;
    BtnCan.Caption := 'Cancelar';
    BtnCan.ModalResult := mrCancel;
    BtnCan.Cancel := True;
    BtnCan.SetBounds(318, Dlg.ClientHeight - 44, 86, 30);

    AplicarTemaEmDialogo(Dlg);
    if Dlg.ShowModal = mrOk then
    begin
      if Confirmar and (Edt1.Text <> Edt2.Text) then
      begin
        ShowMessage('As senhas digitadas não coincidem.');
        Exit;
      end;
      SenhaOut := UTF8String(Edt1.Text);
      Result := True;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.BtnAbrirClick(Sender: TObject);
var
  OD: TOpenDialog;
  SenhaArq: UTF8String;
  NovoDoc: TDocumentoAC;
  CasoAlvo: TCaso;
begin
  if not ConfirmarDescartarAlteracoes then Exit;

  OD := TOpenDialog.Create(Self);
  try
    OD.Title := 'Abrir arquivo BFA';
    OD.Filter := 'Arquivos BFA (*.json;*.bfa;*.ac)|*.json;*.bfa;*.ac|Todos os arquivos (*.*)|*.*';
    if not OD.Execute then Exit;

    SenhaArq := '';
    if ArquivoEstaCriptografado(OD.FileName) then
    begin
      if not CriptoDisponivel then
      begin
        ShowMessage('Este arquivo está protegido por senha, mas a biblioteca libsodium não foi encontrada nesta máquina.');
        Exit;
      end;
      if not PedirSenhaModal('Descriptografar Arquivo',
        'Informe a senha do arquivo selecionado:', False, SenhaArq) then
        Exit;
    end;

    try
      NovoDoc := CarregarDocumento(OD.FileName, SenhaArq);
    except
      on E: Exception do
      begin
        MessageDlg('Não foi possível abrir o arquivo',
          'O arquivo selecionado não pôde ser carregado:' + LineEnding + LineEnding +
          E.Message + LineEnding + LineEnding +
          'Seu trabalho atual em memória foi preservado sem alterações.',
          mtError, [mbOK], 0);
        Exit;
      end;
    end;

    FCasoAtual := nil;
    FreeAndNil(FDoc);
    FDoc := NovoDoc;
    FCaminhoArquivo := OD.FileName;
    FSenhaAtual := SenhaArq;

    if FDoc.Casos.Count = 0 then
      FDoc.Casos.Add(TCaso.Create);

    CasoAlvo := FDoc.BuscarCasoPorId(FDoc.Configuracoes.UltimoCasoId);
    if CasoAlvo = nil then
      CasoAlvo := FDoc.Casos[0];

    ResetarEstadoTrocaDocumento;
    AplicarLargurasColunasSalvas;
    AplicarTamanhoFonte;
    AtualizarVisibilidadeBarraSimbolos;
    AtualizarVisibilidadeCaderno;
    AtualizarVisibilidadeAnalises;
    SelecionarCasoAtual(CasoAlvo);
    AtualizarVisibilidadeMultiCasos;
    AplicarTema;
    MarcarModificado(False);
    FStatusBar.SimpleText := 'Arquivo aberto: ' + FCaminhoArquivo;
  finally
    OD.Free;
  end;
end;

procedure TFormPrincipal.BtnSalvarClick(Sender: TObject);
begin
  SalvarDetalhesPinpointSeNecessario;
  SalvarLargurasColunasAtuais;
  CapturarGeometriaJanelaParaConfig;

  if FCaminhoArquivo = '' then
  begin
    MenuSalvarComoClick(Sender);
    Exit;
  end;

  try
    SalvarDocumento(FDoc, FCaminhoArquivo, FSenhaAtual);
    SalvarPreferenciasLocais(FDoc.Configuracoes);
    MarcarModificado(False);
    FStatusBar.SimpleText := 'Salvo com sucesso: ' + FCaminhoArquivo;
  except
    on E: Exception do
      ShowMessage('Erro ao salvar arquivo: ' + E.Message);
  end;
end;

procedure TFormPrincipal.BtnSenhaClick(Sender: TObject);
var
  NovaSenha: UTF8String;
begin
  if not CriptoDisponivel then
  begin
    MessageDlg(
      'Proteção por senha indisponível',
      'A biblioteca opcional de criptografia (libsodium) não foi encontrada nesta máquina.' + LineEnding +
      'No Windows, coloque libsodium.dll (64-bit) na mesma pasta do BFA.exe; no Linux, instale o pacote libsodium.' + LineEnding + LineEnding +
      'O aplicativo continua funcionando normalmente sem senha.',
      mtWarning, [mbOK], 0
    );
    Exit;
  end;

  if PedirSenhaModal(
    'Proteger Arquivo com Senha',
    'Defina uma senha para criptografar o arquivo ou deixe em branco para salvar sem senha:',
    True, NovaSenha) then
  begin
    FSenhaAtual := NovaSenha;
    MarcarModificado(True);
    if Length(FSenhaAtual) > 0 then
      FStatusBar.SimpleText := 'Proteção por senha ativada. Salve o arquivo para aplicar.'
    else
      FStatusBar.SimpleText := 'Senha removida. O arquivo será salvo em JSON aberto.';
  end;
end;

procedure TFormPrincipal.BtnTemaClick(Sender: TObject);
begin
  FDoc.Configuracoes.TemaEscuro := not FDoc.Configuracoes.TemaEscuro;
  AplicarTema;
  SalvarPreferenciasLocais(FDoc.Configuracoes);
  MarcarModificado(True);
end;

procedure TFormPrincipal.BtnExpCSVClick(Sender: TObject);
var
  SD: TSaveDialog;
begin
  if FCasoAtual = nil then Exit;
  SD := TSaveDialog.Create(Self);
  try
    SD.Title := 'Exportar Tabela para CSV (UTF-8 com BOM)';
    SD.Filter := 'CSV (*.csv)|*.csv';
    SD.DefaultExt := 'csv';
    SD.FileName := NomeBaseArquivoSugerido + '.csv';
    if SD.Execute then
    begin
      ExportarCSV(FCasoAtual, SD.FileName);
      FStatusBar.SimpleText := 'Tabela exportada (CSV): ' + SD.FileName;
    end;
  finally
    SD.Free;
  end;
end;

procedure TFormPrincipal.BtnExpSVGClick(Sender: TObject);
var
  SD: TSaveDialog;
begin
  if FCasoAtual = nil then Exit;
  SD := TSaveDialog.Create(Self);
  try
    SD.Title := 'Exportar Gráfico Vetorial SVG';
    SD.Filter := 'SVG (*.svg)|*.svg';
    SD.DefaultExt := 'svg';
    SD.FileName := NomeBaseArquivoSugerido + '_grafo.svg';
    if SD.Execute then
    begin
      ExportarSVG(FCasoAtual, SD.FileName, FDoc.Configuracoes.TemaEscuro, FGrafo.ModoSolto);
      FStatusBar.SimpleText := 'Gráfico exportado (SVG): ' + SD.FileName;
    end;
  finally
    SD.Free;
  end;
end;

procedure TFormPrincipal.BtnExpImgClick(Sender: TObject);
var
  Dlg: TForm;
  CboFmt, CboEscala: TComboBox;
  ChkTransp, ChkEscuro: TCheckBox;
  BtnOk, BtnCan: TButton;
  Lbl1, Lbl2: TLabel;
  SD: TSaveDialog;
  Escala: Integer;
  EhPNG: Boolean;
begin
  if FCasoAtual = nil then Exit;

  Dlg := TForm.CreateNew(Self);
  try
    Dlg.Caption := 'Exportar Gráfico como PNG / JPG';
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 380;
    Dlg.ClientHeight := 228;

    Lbl1 := TLabel.Create(Dlg);
    Lbl1.Parent := Dlg;
    Lbl1.Caption := 'Formato:';
    Lbl1.SetBounds(16, 16, 100, 18);

    CboFmt := TComboBox.Create(Dlg);
    CboFmt.Parent := Dlg;
    CboFmt.Style := csDropDownList;
    CboFmt.Items.Add('PNG (com canal Alpha real)');
    CboFmt.Items.Add('JPG (qualidade 92)');
    CboFmt.ItemIndex := 0;
    CboFmt.SetBounds(120, 12, 244, 28);
    CboFmt.TabOrder := 0;

    Lbl2 := TLabel.Create(Dlg);
    Lbl2.Parent := Dlg;
    Lbl2.Caption := 'Escala (DPI):';
    Lbl2.SetBounds(16, 54, 100, 18);

    CboEscala := TComboBox.Create(Dlg);
    CboEscala.Parent := Dlg;
    CboEscala.Style := csDropDownList;
    CboEscala.Items.Add('1x');
    CboEscala.Items.Add('2x (Recomendado)');
    CboEscala.Items.Add('3x');
    CboEscala.Items.Add('4x (Ultra HD)');
    CboEscala.ItemIndex := 1;
    CboEscala.SetBounds(120, 50, 244, 28);
    CboEscala.TabOrder := 1;

    ChkTransp := TCheckBox.Create(Dlg);
    ChkTransp.Parent := Dlg;
    ChkTransp.Caption := 'Fundo transparente (somente PNG)';
    ChkTransp.Checked := True;
    ChkTransp.SetBounds(16, 94, 344, 22);
    ChkTransp.TabOrder := 2;

    ChkEscuro := TCheckBox.Create(Dlg);
    ChkEscuro.Parent := Dlg;
    ChkEscuro.Caption := 'Usar tema escuro na imagem';
    ChkEscuro.Checked := FDoc.Configuracoes.TemaEscuro;
    ChkEscuro.SetBounds(16, 124, 344, 22);
    ChkEscuro.TabOrder := 3;

    BtnOk := TButton.Create(Dlg);
    BtnOk.Parent := Dlg;
    BtnOk.Caption := 'Exportar...';
    BtnOk.ModalResult := mrOk;
    BtnOk.Default := True;
    BtnOk.SetBounds(178, 178, 92, 32);
    BtnOk.TabOrder := 4;

    BtnCan := TButton.Create(Dlg);
    BtnCan.Parent := Dlg;
    BtnCan.Caption := 'Cancelar';
    BtnCan.ModalResult := mrCancel;
    BtnCan.Cancel := True;
    BtnCan.SetBounds(278, 178, 86, 32);
    BtnCan.TabOrder := 5;

    AplicarTemaEmDialogo(Dlg);
    if Dlg.ShowModal <> mrOk then Exit;

    EhPNG := (CboFmt.ItemIndex = 0);
    Escala := CboEscala.ItemIndex + 1;

    SD := TSaveDialog.Create(Self);
    try
      if EhPNG then
      begin
        SD.Title := 'Salvar PNG';
        SD.Filter := 'Imagem PNG (*.png)|*.png';
        SD.DefaultExt := 'png';
        SD.FileName := NomeBaseArquivoSugerido + '_grafo.png';
      end
      else
      begin
        SD.Title := 'Salvar JPG';
        SD.Filter := 'Imagem JPEG (*.jpg)|*.jpg';
        SD.DefaultExt := 'jpg';
        SD.FileName := NomeBaseArquivoSugerido + '_grafo.jpg';
      end;

      if SD.Execute then
      begin
        if EhPNG then
          ExportarPNG(FCasoAtual, SD.FileName, Escala, ChkEscuro.Checked, ChkTransp.Checked, FGrafo.ModoSolto)
        else
          ExportarJPG(FCasoAtual, SD.FileName, Escala, ChkEscuro.Checked, FGrafo.ModoSolto);
        FStatusBar.SimpleText := 'Imagem exportada: ' + SD.FileName;
      end;
    finally
      SD.Free;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.BtnExpPDFClick(Sender: TObject);
var
  SD: TSaveDialog;
begin
  if FCasoAtual = nil then Exit;
  SD := TSaveDialog.Create(Self);
  try
    SD.Title := 'Exportar Relatório PDF';
    SD.Filter := 'PDF (*.pdf)|*.pdf';
    SD.DefaultExt := 'pdf';
    SD.FileName := NomeBaseArquivoSugerido + '_relatorio.pdf';
    if SD.Execute then
    begin
      ExportarPDF(FCasoAtual, SD.FileName);
      FStatusBar.SimpleText := 'PDF exportado: ' + SD.FileName;
    end;
  finally
    SD.Free;
  end;
end;

procedure TFormPrincipal.BtnExpMDClick(Sender: TObject);
var
  SD: TSaveDialog;
begin
  if FCasoAtual = nil then Exit;
  SD := TSaveDialog.Create(Self);
  try
    SD.Title := 'Exportar Caderno em Markdown';
    SD.Filter := 'Markdown (*.md)|*.md';
    SD.DefaultExt := 'md';
    SD.FileName := NomeBaseArquivoSugerido + '_caderno.md';
    if SD.Execute then
    begin
      ExportarMarkdown(FCasoAtual, SD.FileName);
      FStatusBar.SimpleText := 'Caderno exportado (Markdown): ' + SD.FileName;
    end;
  finally
    SD.Free;
  end;
end;

procedure TFormPrincipal.BtnExpDOCXClick(Sender: TObject);
var
  SD: TSaveDialog;
begin
  if FCasoAtual = nil then Exit;
  SD := TSaveDialog.Create(Self);
  try
    SD.Title := 'Exportar Caderno em Word (.docx)';
    SD.Filter := 'Documento Word (*.docx)|*.docx';
    SD.DefaultExt := 'docx';
    SD.FileName := NomeBaseArquivoSugerido + '_caderno.docx';
    if SD.Execute then
    begin
      ExportarDOCX(FCasoAtual, SD.FileName);
      FStatusBar.SimpleText := 'Caderno exportado (Word): ' + SD.FileName;
    end;
  finally
    SD.Free;
  end;
end;

function TFormPrincipal.AbrirDialogoExportarImagemSimples(const Titulo, SufixoArq: string;
  out EhPNG: Boolean; out Escala: Integer; out TemaEscuro: Boolean; out Caminho: string): Boolean;
var
  Dlg: TForm;
  CboFmt, CboEscala: TComboBox;
  ChkEscuro: TCheckBox;
  BtnOk, BtnCan: TButton;
  Lbl1, Lbl2: TLabel;
  SD: TSaveDialog;
begin
  Result := False;
  EhPNG := True;
  Escala := 2;
  TemaEscuro := (FDoc <> nil) and FDoc.Configuracoes.TemaEscuro;
  Caminho := '';

  Dlg := TForm.CreateNew(Self);
  try
    Dlg.Caption := Titulo;
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 380;
    Dlg.ClientHeight := 196;

    Lbl1 := TLabel.Create(Dlg);
    Lbl1.Parent := Dlg;
    Lbl1.Caption := 'Formato:';
    Lbl1.SetBounds(16, 16, 100, 18);

    CboFmt := TComboBox.Create(Dlg);
    CboFmt.Parent := Dlg;
    CboFmt.Style := csDropDownList;
    CboFmt.Items.Add('PNG (alta fidelidade)');
    CboFmt.Items.Add('JPG (qualidade 92)');
    CboFmt.ItemIndex := 0;
    CboFmt.SetBounds(120, 12, 244, 28);

    Lbl2 := TLabel.Create(Dlg);
    Lbl2.Parent := Dlg;
    Lbl2.Caption := 'Escala (DPI):';
    Lbl2.SetBounds(16, 54, 100, 18);

    CboEscala := TComboBox.Create(Dlg);
    CboEscala.Parent := Dlg;
    CboEscala.Style := csDropDownList;
    CboEscala.Items.Add('1x');
    CboEscala.Items.Add('2x (Recomendado)');
    CboEscala.Items.Add('3x');
    CboEscala.Items.Add('4x (Ultra HD)');
    CboEscala.ItemIndex := 1;
    CboEscala.SetBounds(120, 50, 244, 28);

    ChkEscuro := TCheckBox.Create(Dlg);
    ChkEscuro.Parent := Dlg;
    ChkEscuro.Caption := 'Usar tema escuro na imagem';
    ChkEscuro.Checked := TemaEscuro;
    ChkEscuro.SetBounds(16, 94, 344, 22);

    BtnOk := TButton.Create(Dlg);
    BtnOk.Parent := Dlg;
    BtnOk.Caption := 'Exportar...';
    BtnOk.ModalResult := mrOk;
    BtnOk.Default := True;
    BtnOk.SetBounds(178, 146, 92, 32);

    BtnCan := TButton.Create(Dlg);
    BtnCan.Parent := Dlg;
    BtnCan.Caption := 'Cancelar';
    BtnCan.ModalResult := mrCancel;
    BtnCan.Cancel := True;
    BtnCan.SetBounds(278, 146, 86, 32);

    AplicarTemaEmDialogo(Dlg);
    if Dlg.ShowModal <> mrOk then Exit;

    EhPNG := (CboFmt.ItemIndex = 0);
    Escala := CboEscala.ItemIndex + 1;
    TemaEscuro := ChkEscuro.Checked;

    SD := TSaveDialog.Create(Self);
    try
      if EhPNG then
      begin
        SD.Title := 'Salvar PNG';
        SD.Filter := 'Imagem PNG (*.png)|*.png';
        SD.DefaultExt := 'png';
        SD.FileName := NomeBaseArquivoSugerido + SufixoArq + '.png';
      end
      else
      begin
        SD.Title := 'Salvar JPG';
        SD.Filter := 'Imagem JPEG (*.jpg)|*.jpg';
        SD.DefaultExt := 'jpg';
        SD.FileName := NomeBaseArquivoSugerido + SufixoArq + '.jpg';
      end;

      if SD.Execute then
      begin
        Caminho := SD.FileName;
        Result := True;
      end;
    finally
      SD.Free;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.BtnExpOrgSVGClick(Sender: TObject);
var
  SD: TSaveDialog;
begin
  if FCasoAtual = nil then Exit;
  if FCasoAtual.Organograma.Nos.Count = 0 then
  begin
    AvisarNaTela('Organograma Funcional vazio', 'Adicione ao menos um nó no Organograma Funcional antes de exportar.');
    Exit;
  end;
  SD := TSaveDialog.Create(Self);
  try
    SD.Title := 'Exportar Organograma Funcional (SVG)';
    SD.Filter := 'SVG (*.svg)|*.svg';
    SD.DefaultExt := 'svg';
    SD.FileName := NomeBaseArquivoSugerido + '_organograma.svg';
    if SD.Execute then
    begin
      ExportarOrganogramaSVG(FCasoAtual, SD.FileName, FDoc.Configuracoes.TemaEscuro);
      FStatusBar.SimpleText := 'Organograma exportado (SVG): ' + SD.FileName;
    end;
  finally
    SD.Free;
  end;
end;

procedure TFormPrincipal.BtnExpOrgImgClick(Sender: TObject);
var
  EhPNG, TemaEscuro: Boolean;
  Escala: Integer;
  Caminho: string;
begin
  if FCasoAtual = nil then Exit;
  if FCasoAtual.Organograma.Nos.Count = 0 then
  begin
    AvisarNaTela('Organograma Funcional vazio', 'Adicione ao menos um nó no Organograma Funcional antes de exportar.');
    Exit;
  end;
  if AbrirDialogoExportarImagemSimples('Exportar Organograma Funcional (PNG / JPG)', '_organograma',
     EhPNG, Escala, TemaEscuro, Caminho) then
  begin
    if EhPNG then
      ExportarOrganogramaPNG(FCasoAtual, Caminho, Escala, TemaEscuro)
    else
      ExportarOrganogramaJPG(FCasoAtual, Caminho, Escala, TemaEscuro);
    FStatusBar.SimpleText := 'Organograma exportado: ' + Caminho;
  end;
end;

procedure TFormPrincipal.SimboloGlobalClick(Sender: TObject);
var
  Simbolo: string;
  Ctrl: TWinControl;
begin
  if not (Sender is TSpeedButton) then Exit;
  Simbolo := TSpeedButton(Sender).Caption;

  Ctrl := ActiveControl;
  if (Ctrl is TCustomEdit) and (not TCustomEdit(Ctrl).ReadOnly) then
  begin
    TCustomEdit(Ctrl).SelText := Simbolo;
    FStatusBar.SimpleText := 'Símbolo inserido: ' + Simbolo;
    Exit;
  end;

  if (Ctrl = FGrid) and (FGrid.Editor is TCustomEdit) and FGrid.EditorMode then
  begin
    TCustomEdit(FGrid.Editor).SelText := Simbolo;
    FStatusBar.SimpleText := 'Símbolo inserido na célula: ' + Simbolo;
    Exit;
  end;

  Clipboard.AsText := Simbolo;
  FStatusBar.SimpleText := 'Símbolo "' + Simbolo + '" copiado para a área de transferência.';
end;

procedure TFormPrincipal.SimboloCadernoClick(Sender: TObject);
var
  Simbolo: string;
begin
  if not (Sender is TSpeedButton) then Exit;
  Simbolo := TSpeedButton(Sender).Caption;
  FMemoNota.SelText := Simbolo;
  if FMemoNota.CanFocus then
    FMemoNota.SetFocus;
end;

function TFormPrincipal.ConfirmarNaTela(const Titulo, Mensagem, TextoConfirmar: string): Boolean;
var
  Dlg: TForm;
  LblMsg: TLabel;
  BtnSim, BtnNao: TButton;
begin
  Result := False;
  Dlg := TForm.CreateNew(Self);
  try
    Dlg.Caption := Titulo;
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 430;
    Dlg.ClientHeight := 168;

    LblMsg := TLabel.Create(Dlg);
    LblMsg.Parent := Dlg;
    LblMsg.WordWrap := True;
    LblMsg.Caption := Mensagem;
    LblMsg.SetBounds(18, 18, 394, 88);

    BtnSim := TButton.Create(Dlg);
    BtnSim.Parent := Dlg;
    BtnSim.Caption := TextoConfirmar;
    BtnSim.ModalResult := mrYes;
    BtnSim.Default := True;
    BtnSim.SetBounds(218, 120, 94, 32);
    BtnSim.TabOrder := 0;

    BtnNao := TButton.Create(Dlg);
    BtnNao.Parent := Dlg;
    BtnNao.Caption := 'Cancelar';
    BtnNao.ModalResult := mrNo;
    BtnNao.Cancel := True;
    BtnNao.SetBounds(320, 120, 94, 32);
    BtnNao.TabOrder := 1;

    AplicarTemaEmDialogo(Dlg);
    Result := (Dlg.ShowModal = mrYes);
  finally
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.AvisarNaTela(const Titulo, Mensagem: string);
var
  Dlg: TForm;
  LblMsg: TLabel;
  BtnOk: TButton;
begin
  Dlg := TForm.CreateNew(Self);
  try
    Dlg.Caption := Titulo;
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 430;
    Dlg.ClientHeight := 164;

    LblMsg := TLabel.Create(Dlg);
    LblMsg.Parent := Dlg;
    LblMsg.WordWrap := True;
    LblMsg.Caption := Mensagem;
    LblMsg.SetBounds(18, 18, 394, 84);

    BtnOk := TButton.Create(Dlg);
    BtnOk.Parent := Dlg;
    BtnOk.Caption := 'OK';
    BtnOk.ModalResult := mrOk;
    BtnOk.Default := True;
    BtnOk.Cancel := True;
    BtnOk.SetBounds(324, 118, 90, 30);

    AplicarTemaEmDialogo(Dlg);
    Dlg.ShowModal;
  finally
    Dlg.Free;
  end;
end;

function TFormPrincipal.AbrirDialogoNovoComportamentoRapido(out NovoComp: TComportamento): Boolean;
const
  PALETA_CORES: array[0..5] of string = (
    '#1D6FD8', '#D97706', '#10B981', '#EF4444', '#8B5CF6', '#EC4899'
  );
var
  Dlg: TForm;
  H: TNovoCompRapidoHelper;
  LblNome, LblDef, LblCor: TLabel;
  EdtNome: TEdit;
  MemDef: TMemo;
  Swatch: TShape;
  BtnCor, BtnOk, BtnCan: TButton;
  I: Integer;
begin
  Result := False;
  NovoComp := nil;
  if FCasoAtual = nil then Exit;

  Dlg := TForm.CreateNew(Self);
  H := TNovoCompRapidoHelper.Create;
  try
    H.CorEscolhida := HexParaCor(PALETA_CORES[FCasoAtual.Comportamentos.Count mod Length(PALETA_CORES)]);

    Dlg.Caption := 'Novo Comportamento-Alvo';
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 460;
    Dlg.ClientHeight := 294;

    LblNome := TLabel.Create(Dlg);
    LblNome.Parent := Dlg;
    LblNome.Caption := 'Nome do comportamento:';
    LblNome.SetBounds(16, 14, 280, 18);

    EdtNome := TEdit.Create(Dlg);
    EdtNome.Parent := Dlg;
    EdtNome.SetBounds(16, 36, 428, 28);
    EdtNome.TabOrder := 0;

    LblDef := TLabel.Create(Dlg);
    LblDef.Parent := Dlg;
    LblDef.Caption := 'Definição operacional:';
    LblDef.SetBounds(16, 74, 280, 18);

    MemDef := TMemo.Create(Dlg);
    MemDef.Parent := Dlg;
    MemDef.SetBounds(16, 96, 428, 86);
    MemDef.ScrollBars := ssAutoVertical;
    MemDef.WordWrap := True;
    MemDef.TabOrder := 1;

    LblCor := TLabel.Create(Dlg);
    LblCor.Parent := Dlg;
    LblCor.Caption := 'Cor:';
    LblCor.SetBounds(16, 196, 44, 18);

    H.ShpPreview := TShape.Create(Dlg);
    H.ShpPreview.Parent := Dlg;
    H.ShpPreview.Shape := stRoundRect;
    H.ShpPreview.SetBounds(56, 192, 46, 28);
    H.ShpPreview.Brush.Color := H.CorEscolhida;
    H.ShpPreview.Pen.Color := $00888888;

    for I := 0 to High(PALETA_CORES) do
    begin
      Swatch := TShape.Create(Dlg);
      Swatch.Parent := Dlg;
      Swatch.Shape := stCircle;
      Swatch.SetBounds(114 + I * 30, 195, 22, 22);
      Swatch.Brush.Color := HexParaCor(PALETA_CORES[I]);
      Swatch.Pen.Color := $00777777;
      Swatch.Cursor := crHandPoint;
      Swatch.OnMouseDown := @H.SwatchPaletaMouseDown;
    end;

    BtnCor := CriarBotaoModal(Dlg, 'Outra cor…', 316, 192, 128, 28, @H.BtnEscolherCorClick);
    BtnCor.TabOrder := 2;

    BtnOk := TButton.Create(Dlg);
    BtnOk.Parent := Dlg;
    BtnOk.Caption := 'Criar';
    BtnOk.ModalResult := mrOk;
    BtnOk.Default := True;
    BtnOk.SetBounds(254, 246, 92, 32);
    BtnOk.TabOrder := 3;

    BtnCan := TButton.Create(Dlg);
    BtnCan.Parent := Dlg;
    BtnCan.Caption := 'Cancelar';
    BtnCan.ModalResult := mrCancel;
    BtnCan.Cancel := True;
    BtnCan.SetBounds(352, 246, 92, 32);
    BtnCan.TabOrder := 4;

    AplicarTemaEmDialogo(Dlg);
    Dlg.ActiveControl := EdtNome;

    while Dlg.ShowModal = mrOk do
    begin
      if Trim(EdtNome.Text) = '' then
      begin
        AvisarNaTela('Campo Obrigatório', 'Informe o nome do comportamento-alvo.');
        if EdtNome.CanFocus then EdtNome.SetFocus;
        Continue;
      end;

      NovoComp := TComportamento.Create;
      NovoComp.Id := GerarId('b-');
      NovoComp.Nome := Trim(EdtNome.Text);
      NovoComp.DefinicaoOperacional := Trim(MemDef.Text);
      NovoComp.CorHex := CorParaHex(H.CorEscolhida);
      NovoComp.Status := 'ativo';
      FCasoAtual.Comportamentos.Add(NovoComp);
      MarcarModificado(True);
      Result := True;
      Break;
    end;
  finally
    H.Free;
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.BtnAddLinhaClick(Sender: TObject);
var
  L: TLinha;
  SnapAnt: string;
  CriouComp: Boolean;
begin
  if FCasoAtual = nil then Exit;

  SnapAnt := FGrafo.CapturarSnapshotEstado;
  L := TLinha.Create;
  L.NumeroCurto := FCasoAtual.ProximoNumeroCurto;
  if (FGrafo.FiltroComportamentoId <> '') and
     (FCasoAtual.BuscarComportamentoPorId(FGrafo.FiltroComportamentoId) <> nil) then
    L.ComportamentoId := FGrafo.FiltroComportamentoId
  else if FCasoAtual.Comportamentos.Count = 1 then
    L.ComportamentoId := FCasoAtual.Comportamentos[0].Id;

  CriouComp := False;
  if AbrirDialogoEditarLinha(L, False, CriouComp) then
  begin
    L.RegistrarHistorico('Linha criada');
    FCasoAtual.Linhas.Add(L);
    FCasoAtual.ObterOuCriarPosicao(L.Id);
    if FGrafo.ModoSolto then
      FCasoAtual.GarantirPosicoesSoltasLinha(L.Id);

    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarTudo;
    SincronizarSelecaoLinha(L);
    FStatusBar.SimpleText := Format('Contingência #%d adicionada.', [L.NumeroCurto]);
  end
  else
  begin
    L.Free;
    if CriouComp then
    begin
      FGrafo.RegistrarUndoExterno(SnapAnt);
      AtualizarTudo;
    end;
  end;
end;

procedure TFormPrincipal.BtnDelLinhaClick(Sender: TObject);
var
  L: TLinha;
  SnapAnt: string;
begin
  L := ObterLinhaSelecionadaGrid;
  if L = nil then Exit;

  if ConfirmarNaTela('Excluir Contingência',
    Format('Confirma excluir a contingência #%d? Ligações e posições associadas no grafo também serão removidas.', [L.NumeroCurto]),
    'Excluir') then
  begin
    SnapAnt := FGrafo.CapturarSnapshotEstado;
    if FLinhaDiagramaId = L.Id then FLinhaDiagramaId := '';
    FCasoAtual.RemoverLinhaPorId(L.Id);
    FGrafo.LinhaSelecionada := nil;
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarTudo;
  end;
end;

function TFormPrincipal.AbrirDialogoEditarLinha(L: TLinha; FocarData: Boolean): Boolean;
var
  CriouCompDummy: Boolean;
begin
  Result := AbrirDialogoEditarLinha(L, FocarData, CriouCompDummy);
end;

function TFormPrincipal.AbrirDialogoEditarLinha(L: TLinha; FocarData: Boolean; out CriouCompExtra: Boolean): Boolean;
var
  Dlg: TForm;
  Helper: TDlgEditarLinhaHelper;
  FlowSimbDlg: TFlowPanel;
  EdtData, EdtFase, EdtMO, SpnCont: TEdit;
  CboComp, CboFunc: TComboBox;
  MemA, MemR, MemC, MemObs: TMemo;
  BtnOk, BtnCan: TButton;
  I: Integer;
  BtnSimb: TBotaoPlano;
  Comp: TComportamento;

  procedure AddLbl(const Txt: string; X, Y: Integer);
  var
    Lb: TLabel;
  begin
    Lb := TLabel.Create(Dlg);
    Lb.Parent := Dlg;
    Lb.Caption := Txt;
    Lb.SetBounds(X, Y, 260, 18);
  end;

begin
  Result := False;
  CriouCompExtra := False;
  if (L = nil) or (FCasoAtual = nil) then Exit;

  Dlg := TForm.CreateNew(Self);
  Helper := TDlgEditarLinhaHelper.Create;
  try
    Helper.FormPai := Self;
    Helper.Dlg := Dlg;
    Helper.CriouComportamento := False;
    Dlg.Caption := Format('Editar Contingência #%d', [L.NumeroCurto]);
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 660;
    Dlg.ClientHeight := 580;

    FlowSimbDlg := TFlowPanel.Create(Dlg);
    FlowSimbDlg.Parent := Dlg;
    FlowSimbDlg.SetBounds(16, 10, 628, 36);
    FlowSimbDlg.BevelOuter := bvNone;
    for I := Low(SIMBOLOS_AC) to High(SIMBOLOS_AC) do
    begin
      BtnSimb := CriarBotaoFlow(FlowSimbDlg, SIMBOLOS_AC[I], 41, 27, @Helper.SimboloDlgClick, False, 3);
      BtnSimb.Hint := 'Inserir ' + SIMBOLOS_AC[I] + ' no campo em edição';
      BtnSimb.ShowHint := True;
    end;

    AddLbl('Data (YYYY-MM-DD):', 16, 54);
    EdtData := TEdit.Create(Dlg);
    EdtData.Parent := Dlg;
    EdtData.Text := L.Data;
    EdtData.SetBounds(16, 74, 138, 28);
    EdtData.OnEnter := @Helper.ControlEnter;
    EdtData.TabOrder := 0;

    AddLbl('Fase:', 166, 54);
    EdtFase := TEdit.Create(Dlg);
    EdtFase.Parent := Dlg;
    EdtFase.Text := L.Fase;
    EdtFase.SetBounds(166, 74, 170, 28);
    EdtFase.OnEnter := @Helper.ControlEnter;
    EdtFase.TabOrder := 1;

    AddLbl('Comportamento-Alvo:', 348, 54);
    CboComp := TComboBox.Create(Dlg);
    CboComp.Parent := Dlg;
    CboComp.Style := csDropDownList;
    Helper.CboCompRef := CboComp;
    Helper.PopularComboComportamentos(L.ComportamentoId);
    CboComp.OnChange := @Helper.CboCompChange;
    CboComp.SetBounds(348, 74, 296, 28);
    CboComp.TabOrder := 2;

    AddLbl('Antecedente (A):', 16, 112);
    MemA := TMemo.Create(Dlg);
    MemA.Parent := Dlg;
    MemA.Text := L.Antecedente;
    MemA.SetBounds(16, 132, 628, 64);
    MemA.ScrollBars := ssAutoVertical;
    MemA.OnEnter := @Helper.ControlEnter;
    MemA.TabOrder := 3;
    Helper.AlvoPadrao := MemA;

    AddLbl('Resposta (R):', 16, 204);
    MemR := TMemo.Create(Dlg);
    MemR.Parent := Dlg;
    MemR.Text := L.Resposta;
    MemR.SetBounds(16, 224, 628, 64);
    MemR.ScrollBars := ssAutoVertical;
    MemR.OnEnter := @Helper.ControlEnter;
    MemR.TabOrder := 4;

    AddLbl('Consequência (C):', 16, 296);
    MemC := TMemo.Create(Dlg);
    MemC.Parent := Dlg;
    MemC.Text := L.Consequencia;
    MemC.SetBounds(16, 316, 628, 64);
    MemC.ScrollBars := ssAutoVertical;
    MemC.OnEnter := @Helper.ControlEnter;
    MemC.TabOrder := 5;

    AddLbl('Função:', 16, 390);
    CboFunc := TComboBox.Create(Dlg);
    CboFunc.Parent := Dlg;
    for I := Low(FUNCOES_PADRAO) to High(FUNCOES_PADRAO) do
      CboFunc.Items.Add(FUNCOES_PADRAO[I]);
    CboFunc.Text := L.Funcao;
    CboFunc.SetBounds(16, 410, 188, 28);
    CboFunc.TabOrder := 6;

    AddLbl('Contagem:', 216, 390);
    SpnCont := TEdit.Create(Dlg);
    SpnCont.Parent := Dlg;
    SpnCont.Text := IntToStr(L.Contagem);
    SpnCont.SetBounds(216, 410, 74, 28);
    SpnCont.OnEnter := @Helper.ControlEnter;
    SpnCont.TabOrder := 7;

    AddLbl('Operação Motivadora (MO):', 302, 390);
    EdtMO := TEdit.Create(Dlg);
    EdtMO.Parent := Dlg;
    EdtMO.Text := L.OperacaoMotivadora;
    EdtMO.SetBounds(302, 410, 342, 28);
    EdtMO.OnEnter := @Helper.ControlEnter;
    EdtMO.TabOrder := 8;

    AddLbl('Observações:', 16, 448);
    MemObs := TMemo.Create(Dlg);
    MemObs.Parent := Dlg;
    MemObs.Text := L.Observacoes;
    MemObs.SetBounds(16, 468, 628, 56);
    MemObs.ScrollBars := ssAutoVertical;
    MemObs.OnEnter := @Helper.ControlEnter;
    MemObs.TabOrder := 9;

    BtnOk := TButton.Create(Dlg);
    BtnOk.Parent := Dlg;
    BtnOk.Caption := 'Salvar';
    BtnOk.ModalResult := mrOk;
    BtnOk.Default := True;
    BtnOk.SetBounds(458, 536, 90, 32);
    BtnOk.TabOrder := 10;

    BtnCan := TButton.Create(Dlg);
    BtnCan.Parent := Dlg;
    BtnCan.Caption := 'Cancelar';
    BtnCan.ModalResult := mrCancel;
    BtnCan.Cancel := True;
    BtnCan.SetBounds(554, 536, 90, 32);
    BtnCan.TabOrder := 11;

    AplicarTemaEmDialogo(Dlg);
    if FocarData then
      Dlg.ActiveControl := EdtData
    else
      Dlg.ActiveControl := MemA;

    if Dlg.ShowModal = mrOk then
    begin
      L.Data := Trim(EdtData.Text);
      L.Fase := Trim(EdtFase.Text);
      if (CboComp.ItemIndex > 0) and (CboComp.Items.Objects[CboComp.ItemIndex] is TComportamento) then
      begin
        Comp := TComportamento(CboComp.Items.Objects[CboComp.ItemIndex]);
        L.ComportamentoId := Comp.Id;
      end
      else
        L.ComportamentoId := '';

      L.Antecedente := Trim(MemA.Text);
      L.Resposta := Trim(MemR.Text);
      L.Consequencia := Trim(MemC.Text);
      L.Funcao := Trim(CboFunc.Text);
      L.Contagem := Max(1, StrToIntDef(Trim(SpnCont.Text), 1));
      L.OperacaoMotivadora := Trim(EdtMO.Text);
      L.Observacoes := Trim(MemObs.Text);
      L.RegistrarHistorico('Contingência editada via diálogo');
      Result := True;
    end;
    CriouCompExtra := Helper.CriouComportamento;
  finally
    Helper.Free;
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.AbrirDialogoHistorico(L: TLinha);
var
  Dlg: TForm;
  Mem: TMemo;
  BtnOk: TButton;
begin
  if L = nil then Exit;
  Dlg := TForm.CreateNew(Self);
  try
    Dlg.Caption := Format('Histórico da Contingência #%d', [L.NumeroCurto]);
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 540;
    Dlg.ClientHeight := 340;

    Mem := TMemo.Create(Dlg);
    Mem.Parent := Dlg;
    Mem.ReadOnly := True;
    Mem.WordWrap := True;
    Mem.ScrollBars := ssAutoVertical;
    Mem.SetBounds(12, 12, 516, 276);
    if L.Historico.Count = 0 then
      Mem.Lines.Add('(Nenhum evento registrado no histórico desta linha.)')
    else
      Mem.Lines.Assign(L.Historico);

    BtnOk := TButton.Create(Dlg);
    BtnOk.Parent := Dlg;
    BtnOk.Caption := 'Fechar';
    BtnOk.ModalResult := mrOk;
    BtnOk.Default := True;
    BtnOk.Cancel := True;
    BtnOk.SetBounds(438, 298, 90, 30);

    AplicarTemaEmDialogo(Dlg);
    Dlg.ShowModal;
  finally
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.BtnEditLinhaClick(Sender: TObject);
var
  L: TLinha;
  SnapAnt: string;
  CriouComp: Boolean;
begin
  if FPages.ActivePage = FTabDiagrama then
    L := ObterLinhaDiagrama
  else if FPages.ActivePage = FTabGrafo then
    L := FGrafo.LinhaSelecionada
  else
    L := ObterLinhaSelecionadaGrid;

  if L = nil then Exit;
  SnapAnt := FGrafo.CapturarSnapshotEstado;
  CriouComp := False;
  if AbrirDialogoEditarLinha(L, False, CriouComp) then
  begin
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarTudo;
    SincronizarSelecaoLinha(L);
  end
  else if CriouComp then
  begin
    FGrafo.RegistrarUndoExterno(SnapAnt);
    AtualizarTudo;
  end;
end;

procedure TFormPrincipal.BtnHistLinhaClick(Sender: TObject);
var
  L: TLinha;
begin
  L := ObterLinhaSelecionadaGrid;
  if L = nil then
  begin
    ShowMessage('Selecione uma linha na tabela para visualizar o histórico.');
    Exit;
  end;
  AbrirDialogoHistorico(L);
end;

procedure TFormPrincipal.BtnVerNoGrafoClick(Sender: TObject);
var
  L: TLinha;
begin
  if FPages.ActivePage = FTabDiagrama then
    L := ObterLinhaDiagrama
  else
    L := ObterLinhaSelecionadaGrid;

  if L = nil then Exit;
  FPages.ActivePage := FTabGrafo;
  FGrafo.CentralizarEmLinha(L);
end;

procedure TFormPrincipal.EdtFiltroTextoChange(Sender: TObject);
begin
  AtualizarGrid;
end;

procedure TFormPrincipal.GridSelection(Sender: TObject; aCol, aRow: Integer);
var
  L: TLinha;
begin
  if FAtualizandoUI then Exit;
  L := ObterLinhaSelecionadaGrid;
  if L <> nil then
  begin
    FLinhaDiagramaId := L.Id;
    FGrafo.LinhaSelecionada := L;
    AtualizarEstadoBotoesGrafo;
    FPaintDiagrama.Invalidate;
  end;
  FGrid.Invalidate;
end;

procedure TFormPrincipal.GridMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  ACol, ARow: Integer;
  L: TLinha;
begin
  if Button <> mbLeft then Exit;
  FGrid.MouseToCell(X, Y, ACol, ARow);
  if (ARow >= 1) and (ARow < FGrid.RowCount) then
  begin
    if ACol in [0, 1] then
      FGrid.Row := ARow;
    L := ObterLinhaSelecionadaGrid;
    if (L <> nil) and (FGrafo.LinhaSelecionada <> L) then
      SincronizarSelecaoLinha(L);
  end;
end;

procedure TFormPrincipal.GridHeaderSized(Sender: TObject; IsColumn: Boolean; Index: Integer);
begin
  if IsColumn then
  begin
    if Index = 7 then
      GarantirLargurasMinimasGrid;
    AjustarAlturasLinhasGrid;
    SalvarLargurasColunasAtuais;
    SalvarPreferenciasLocais(FDoc.Configuracoes);
    MarcarModificado(True);
  end;
end;

procedure TFormPrincipal.GridGetCellHint(Sender: TObject; ACol, ARow: Integer; var HintText: string);
var
  IdxVis, ColIdx: Integer;
  L: TLinha;
  Comp: TComportamento;
  ValCelula, NomeComp: string;
begin
  HintText := '';
  if ARow = 0 then
  begin
    if ACol < FGrid.FixedCols then
      HintText := FGrid.Cells[ACol, 0]
    else
    begin
      ColIdx := ACol - FGrid.FixedCols;
      if (ColIdx >= 0) and (ColIdx < FGrid.Columns.Count) then
        HintText := FGrid.Columns[ColIdx].Title.Caption;
    end;
    Exit;
  end;
  if (FCasoAtual = nil) or (ARow < 1) then Exit;
  IdxVis := ARow - 1;
  if (IdxVis < 0) or (IdxVis >= Length(FFiltroIndices)) then Exit;

  L := FCasoAtual.Linhas[FFiltroIndices[IdxVis]];
  Comp := FCasoAtual.BuscarComportamentoPorId(L.ComportamentoId);
  if Comp <> nil then NomeComp := Comp.Nome else NomeComp := '(não atribuído)';

  ValCelula := Trim(FGrid.Cells[ACol, ARow]);
  if ACol in [0, 1] then
    HintText := Format('#%d (%s) — Duplo clique para editar contingência completa', [L.NumeroCurto, L.Data])
  else if ValCelula <> '' then
    HintText := CortarUTF8Seguro(ValCelula, 1600) + LineEnding +
      Format('— Contingência #%d | %s | %s | Função: %s',
        [L.NumeroCurto, NomeComp, IfThen(L.Fase <> '', L.Fase, 'Sem fase'), IfThen(L.Funcao <> '', L.Funcao, '—')]);
end;

procedure TFormPrincipal.GridDrawCell(Sender: TObject; aCol, aRow: Integer;
  aRect: TRect; aState: TGridDrawState);
var
  C: TCanvas;
  Escuro, LinhaSel: Boolean;
  CorBg, CorTxt, CorAcc, CorComp: TColor;
  Txt: string;
  RTexto, RPill: TRect;
  TS: TTextStyle;
  IdxVis, ColIdx, WFunc, SavedDC: Integer;
  L: TLinha;
  Comp: TComportamento;
begin
  C := FGrid.Canvas;
  Escuro := FDoc.Configuracoes.TemaEscuro;
  if Escuro then CorAcc := COR_DESTAQUE_ESCURO else CorAcc := COR_DESTAQUE_CLARO;

  // Cabeçalho (corrige títulos das colunas roláveis gerenciadas por FGrid.Columns)
  if aRow = 0 then
  begin
    if aCol < FGrid.FixedCols then
      Txt := FGrid.Cells[aCol, 0]
    else
    begin
      ColIdx := aCol - FGrid.FixedCols;
      if (ColIdx >= 0) and (ColIdx < FGrid.Columns.Count) then
        Txt := FGrid.Columns[ColIdx].Title.Caption
      else
        Txt := FGrid.Cells[aCol, 0];
    end;

    C.Brush.Style := bsSolid;
    C.Brush.Color := FGrid.FixedColor;
    C.FillRect(aRect);
    C.Font.Assign(FGrid.TitleFont);
    C.Font.Style := [fsBold];
    C.Font.Color := FGrid.Font.Color;
    RTexto := Rect(aRect.Left + 8, aRect.Top + 4, aRect.Right - 6, aRect.Bottom - 4);
    TS := C.TextStyle;
    TS.Layout := tlCenter;
    TS.SingleLine := (C.TextWidth(Txt) <= Max(10, RTexto.Right - RTexto.Left));
    TS.Wordbreak := not TS.SingleLine;
    TS.Clipping := True;
    C.Brush.Style := bsClear;
    C.TextRect(RTexto, RTexto.Left, RTexto.Top, Txt, TS);
    Exit;
  end;

  Txt := FGrid.Cells[aCol, aRow];

  LinhaSel := (aRow = FGrid.Row);
  if LinhaSel then
  begin
    if Escuro then CorBg := $004A3826 else CorBg := $00FCEEE2;
  end
  else if aCol < FGrid.FixedCols then
    CorBg := FGrid.FixedColor
  else if (aRow mod 2) = 0 then
    CorBg := FGrid.AlternateColor
  else
    CorBg := FGrid.Color;

  CorTxt := FGrid.Font.Color;

  C.Brush.Style := bsSolid;
  C.Brush.Color := CorBg;
  C.FillRect(aRect);

  if LinhaSel and (aCol = 0) then
  begin
    C.Brush.Color := CorAcc;
    C.FillRect(Rect(aRect.Left, aRect.Top, aRect.Left + 4, aRect.Bottom));
  end;

  L := nil;
  Comp := nil;
  IdxVis := aRow - 1;
  if (FCasoAtual <> nil) and (IdxVis >= 0) and (IdxVis < Length(FFiltroIndices)) then
  begin
    L := FCasoAtual.Linhas[FFiltroIndices[IdxVis]];
    Comp := FCasoAtual.BuscarComportamentoPorId(L.ComportamentoId);
  end;

  RTexto := Rect(aRect.Left + 9, aRect.Top + 6, aRect.Right - 8, aRect.Bottom - 6);

  if (aCol = 3) and (Comp <> nil) then
  begin
    CorComp := HexParaCor(Comp.CorHex, CorAcc);
    C.Brush.Style := bsSolid;
    C.Brush.Color := CorComp;
    C.Pen.Style := psClear;
    C.Ellipse(aRect.Left + 8, aRect.Top + 10, aRect.Left + 18, aRect.Top + 20);
    RTexto.Left := aRect.Left + 24;
  end;

  // Pílula na coluna 7 (Função) com sobrescritos garantidos via DesenharTextoAC e recorte seguro
  if (aCol = 7) and (Trim(Txt) <> '') then
  begin
    C.Font.Assign(FGrid.Font);
    C.Font.Style := [fsBold];
    WFunc := LarguraTextoAC(C, Txt);
    RPill := Rect(
      aRect.Left + 8,
      aRect.Top + 8,
      Min(aRect.Right - 6, aRect.Left + 24 + WFunc),
      Min(aRect.Bottom - 8, aRect.Top + 16 + C.TextHeight('S'))
    );
    C.Brush.Style := bsSolid;
    C.Brush.Color := CorBadgeFuncao(Txt, Escuro);
    C.Pen.Style := psClear;
    C.RoundRect(RPill.Left, RPill.Top, RPill.Right, RPill.Bottom, 6, 6);
    C.Brush.Style := bsClear;
    C.Font.Color := clWhite;
    SavedDC := SaveDC(C.Handle);
    try
      IntersectClipRect(C.Handle, RPill.Left + 4, RPill.Top, RPill.Right - 4, RPill.Bottom);
      DesenharTextoAC(
        C,
        RPill.Left + 8,
        RPill.Top + Max(1, (RPill.Bottom - RPill.Top - C.TextHeight('S')) div 2),
        Txt
      );
    finally
      RestoreDC(C.Handle, SavedDC);
    end;
    Exit;
  end;

  C.Brush.Style := bsClear;
  C.Font.Assign(FGrid.Font);
  if aCol = 0 then
    C.Font.Style := [fsBold]
  else
    C.Font.Style := [];
  C.Font.Color := CorTxt;

  TS := C.TextStyle;
  TS.Wordbreak := not (aCol in [0, 1]);
  TS.SingleLine := (aCol in [0, 1]);
  TS.Layout := tlTop;
  TS.Clipping := True;
  C.TextRect(RTexto, RTexto.Left, RTexto.Top, Txt, TS);
end;

procedure TFormPrincipal.GridValidateEntry(Sender: TObject; aCol, aRow: Integer;
  const OldValue: string; var NewValue: string);
var
  IdxVis: Integer;
  L: TLinha;
  Comp: TComportamento;
  P: Integer;
  SnapAnt: string;
begin
  if FAtualizandoUI or (FCasoAtual = nil) or (aRow < 1) then Exit;
  if OldValue = NewValue then Exit;

  IdxVis := aRow - 1;
  if (IdxVis < 0) or (IdxVis >= Length(FFiltroIndices)) then Exit;
  L := FCasoAtual.Linhas[FFiltroIndices[IdxVis]];
  SnapAnt := FGrafo.CapturarSnapshotEstado;

  case aCol of
    1:
      begin
        L.Data := Trim(NewValue);
        L.RegistrarHistorico('Data alterada para "' + L.Data + '"');
      end;
    2:
      begin
        L.Fase := Trim(NewValue);
        L.RegistrarHistorico('Fase alterada para "' + L.Fase + '"');
      end;
    3:
      begin
        Comp := FCasoAtual.BuscarComportamentoPorNome(NewValue);
        if Comp <> nil then
          L.ComportamentoId := Comp.Id
        else
          L.ComportamentoId := '';
        L.RegistrarHistorico('Comportamento alterado para "' + Trim(NewValue) + '"');
      end;
    4:
      begin
        L.Antecedente := Trim(NewValue);
        L.RegistrarHistorico('Antecedente atualizado');
      end;
    5:
      begin
        L.Resposta := Trim(NewValue);
        L.RegistrarHistorico('Resposta atualizada');
      end;
    6:
      begin
        L.Consequencia := Trim(NewValue);
        L.RegistrarHistorico('Consequência atualizada');
      end;
    7:
      begin
        L.Funcao := Trim(NewValue);
        L.RegistrarHistorico('Função alterada para "' + L.Funcao + '"');
      end;
    8:
      begin
        P := Pos('|', NewValue);
        if P > 0 then
        begin
          L.OperacaoMotivadora := Trim(Copy(NewValue, 1, P - 1));
          L.Observacoes := Trim(Copy(NewValue, P + 1, MaxInt));
        end
        else
          L.OperacaoMotivadora := Trim(NewValue);
        L.RegistrarHistorico('MO / Observações atualizadas');
      end;
  end;

  FGrafo.RegistrarUndoExterno(SnapAnt);
  MarcarModificado(True);
  AtualizarEstadoBotoesGrafo;
  AtualizarAnalises;
  AtualizarFiltrosGrafoCombos;
  FGrafo.Invalidate;
  FPaintDiagrama.Invalidate;
end;

procedure TFormPrincipal.GridDblClick(Sender: TObject);
var
  P: TPoint;
  ACol, ARow: Integer;
  L: TLinha;
  SnapAnt: string;
  CriouComp: Boolean;
begin
  P := FGrid.ScreenToClient(Mouse.CursorPos);
  FGrid.MouseToCell(P.X, P.Y, ACol, ARow);
  if (ARow >= 1) and (ACol in [0, 1]) then
  begin
    FGrid.Row := ARow;
    L := ObterLinhaSelecionadaGrid;
    if L = nil then Exit;
    SnapAnt := FGrafo.CapturarSnapshotEstado;
    CriouComp := False;
    if AbrirDialogoEditarLinha(L, ACol = 1, CriouComp) then
    begin
      FGrafo.RegistrarUndoExterno(SnapAnt);
      MarcarModificado(True);
      AtualizarTudo;
      SincronizarSelecaoLinha(L);
    end
    else if CriouComp then
    begin
      FGrafo.RegistrarUndoExterno(SnapAnt);
      AtualizarTudo;
    end;
  end;
end;

procedure TFormPrincipal.BtnDiagAntClick(Sender: TObject);
var
  L: TLinha;
  I: Integer;
begin
  if (FCasoAtual = nil) or (FCasoAtual.Linhas.Count = 0) then Exit;
  L := ObterLinhaDiagrama;
  if L = nil then Exit;
  for I := 0 to FCasoAtual.Linhas.Count - 1 do
    if FCasoAtual.Linhas[I].Id = L.Id then
    begin
      if I > 0 then
        SincronizarSelecaoLinha(FCasoAtual.Linhas[I - 1]);
      Exit;
    end;
end;

procedure TFormPrincipal.BtnDiagProxClick(Sender: TObject);
var
  L: TLinha;
  I: Integer;
begin
  if (FCasoAtual = nil) or (FCasoAtual.Linhas.Count = 0) then Exit;
  L := ObterLinhaDiagrama;
  if L = nil then Exit;
  for I := 0 to FCasoAtual.Linhas.Count - 1 do
    if FCasoAtual.Linhas[I].Id = L.Id then
    begin
      if I < FCasoAtual.Linhas.Count - 1 then
        SincronizarSelecaoLinha(FCasoAtual.Linhas[I + 1]);
      Exit;
    end;
end;

procedure TFormPrincipal.PaintDiagrama(Sender: TObject);
var
  C: TCanvas;
  W, H, Margem, CardW, CardH, Gap, TopY, X1, X2, X3, TamF: Integer;
  Escuro: Boolean;
  CorFundo, CorCard, CorBorda, CorTexto, CorTextoSec, CorAccent, CorSeta: TColor;
  L, Dest: TLinha;
  Comp: TComportamento;
  I: Integer;
  LigTxt: string;

  procedure DesenharCartaoARC(const Titulo, Subtitulo, Conteudo: string;
    X, Y, Larg, Alt: Integer; CorTopo: TColor);
  var
    R: TRect;
    TS: TTextStyle;
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := CorCard;
    C.Pen.Style := psSolid;
    C.Pen.Color := CorBorda;
    C.Pen.Width := 1;
    C.RoundRect(X, Y, X + Larg, Y + Alt, 10, 10);

    C.Brush.Color := CorTopo;
    C.Pen.Style := psClear;
    C.RoundRect(X + 1, Y + 1, X + Larg - 1, Y + 40, 10, 10);
    C.FillRect(Rect(X + 1, Y + 28, X + Larg - 1, Y + 40));

    C.Brush.Style := bsClear;
    C.Font.Name := NomeFonteSistema;
    C.Font.Size := TamF + 1;
    C.Font.Style := [fsBold];
    C.Font.Color := CorTextoContraste(CorTopo);
    DesenharTextoAC(C, X + 14, Y + 10, Titulo);

    if Subtitulo <> '' then
    begin
      C.Font.Size := Max(8, TamF - 1);
      C.Font.Style := [];
      DesenharTextoAC(C, Max(X + 120, X + Larg - LarguraTextoAC(C, Subtitulo) - 12), Y + 12, Subtitulo);
    end;

    R := Rect(X + 14, Y + 52, X + Larg - 14, Y + Alt - 14);
    C.Font.Size := TamF;
    C.Font.Style := [];
    C.Font.Color := CorTexto;
    TS := C.TextStyle;
    TS.Wordbreak := True;
    TS.SingleLine := False;
    TS.Clipping := True;
    if Trim(Conteudo) <> '' then
      C.TextRect(R, R.Left, R.Top, CortarUTF8Seguro(Conteudo, 800), TS)
    else
      C.TextRect(R, R.Left, R.Top, '(não preenchido)', TS);
  end;

  procedure DesenharSetaHorizontal(AX1, AX2, AY: Integer);
  var
    Pts: array[0..2] of TPoint;
  begin
    C.Pen.Style := psSolid;
    C.Pen.Color := CorSeta;
    C.Pen.Width := 3;
    C.Line(AX1, AY, AX2 - 10, AY);
    C.Brush.Style := bsSolid;
    C.Brush.Color := CorSeta;
    Pts[0] := Point(AX2, AY);
    Pts[1] := Point(AX2 - 12, AY - 7);
    Pts[2] := Point(AX2 - 12, AY + 7);
    C.Polygon(Pts);
  end;

var
  RBox: TRect;
  TS: TTextStyle;
  InfoMeta: string;
begin
  C := FPaintDiagrama.Canvas;
  W := FPaintDiagrama.Width;
  H := FPaintDiagrama.Height;
  Escuro := FDoc.Configuracoes.TemaEscuro;
  TamF := EnsureRange(FDoc.Configuracoes.TamanhoFonte, 9, 16);

  if Escuro then
  begin
    CorFundo := $001E1916;
    CorCard := $00322A24;
    CorBorda := $004D4138;
    CorTexto := $00F7F2ED;
    CorTextoSec := $00BDB0A4;
    CorSeta := COR_DESTAQUE_ESCURO;
  end
  else
  begin
    CorFundo := $00FAF7F5;
    CorCard := clWhite;
    CorBorda := $00DFD6CC;
    CorTexto := $00241C16;
    CorTextoSec := $006A5C4F;
    CorSeta := COR_DESTAQUE_CLARO;
  end;

  C.Brush.Style := bsSolid;
  C.Brush.Color := CorFundo;
  C.FillRect(0, 0, W, H);

  L := ObterLinhaDiagrama;
  if L = nil then
  begin
    FLblDiagInfo.Caption := 'Nenhuma contingência selecionada';
    C.Brush.Style := bsClear;
    C.Font.Color := CorTextoSec;
    C.Font.Size := TamF;
    C.TextOut(24, 24, 'Selecione ou crie uma contingência na Tabela para visualizar o diagrama A → R → C.');
    Exit;
  end;

  Comp := FCasoAtual.BuscarComportamentoPorId(L.ComportamentoId);
  if Comp <> nil then
    CorAccent := HexParaCor(Comp.CorHex, CorSeta)
  else
    CorAccent := $008C7E70;

  FLblDiagInfo.Caption := Format('Contingência #%d  |  %s  |  %s',
    [L.NumeroCurto, L.Fase, L.Data]);

  Margem := 20;

  C.Brush.Style := bsSolid;
  C.Brush.Color := CorCard;
  C.Pen.Style := psSolid;
  C.Pen.Color := CorAccent;
  C.Pen.Width := 2;
  C.RoundRect(Margem, 14, W - Margem, 122, 10, 10);

  C.Brush.Style := bsClear;
  C.Font.Name := NomeFonteSistema;
  C.Font.Size := TamF + 1;
  C.Font.Style := [fsBold];
  C.Font.Color := CorAccent;
  if Comp <> nil then
    C.TextOut(Margem + 14, 22, Format('#%d — Comportamento-Alvo: %s', [L.NumeroCurto, CortarUTF8Seguro(Comp.Nome, 80)]))
  else
    C.TextOut(Margem + 14, 22, Format('#%d — Contingência (sem comportamento atribuído)', [L.NumeroCurto]));

  C.Font.Size := Max(9, TamF - 1);
  C.Font.Style := [];
  C.Font.Color := CorTextoSec;
  InfoMeta := Format('Fase: %s    |    Data: %s    |    Contagem: %dx    |    Função: %s',
    [IfThen(L.Fase <> '', L.Fase, '—'),
     IfThen(L.Data <> '', L.Data, '—'),
     L.Contagem,
     IfThen(L.Funcao <> '', L.Funcao, '—')]);
  DesenharTextoAC(C, Margem + 14, 48, InfoMeta);

  C.Font.Style := [fsBold];
  C.Font.Color := CorTexto;
  C.TextOut(Margem + 14, 72, 'MO: ');
  C.Font.Style := [];
  C.TextOut(Margem + 52, 72, CortarUTF8Seguro(IfThen(Trim(L.OperacaoMotivadora) <> '', L.OperacaoMotivadora, '(não informada)'), 120));

  if (Comp <> nil) and (Trim(Comp.DefinicaoOperacional) <> '') then
  begin
    C.Font.Size := Max(8, TamF - 2);
    C.Font.Color := CorTextoSec;
    C.TextOut(Margem + 14, 96, 'Def. operacional: ' + CortarUTF8Seguro(Comp.DefinicaoOperacional, 130));
  end;

  TopY := 138;
  Gap := 36;
  CardW := Max(140, (W - 2 * Margem - 2 * Gap) div 3);
  CardH := Max(150, Min(280, H - TopY - 108));

  X1 := Margem;
  X2 := X1 + CardW + Gap;
  X3 := X2 + CardW + Gap;

  DesenharCartaoARC('[A] Antecedente', 'Sᴰ / Contexto', L.Antecedente, X1, TopY, CardW, CardH, CorSeta);
  DesenharSetaHorizontal(X1 + CardW + 4, X2 - 4, TopY + CardH div 2);

  DesenharCartaoARC('[R] Resposta', IfThen(Comp <> nil, CortarUTF8Seguro(Comp.Nome, 24), ''), L.Resposta, X2, TopY, CardW, CardH, CorAccent);
  DesenharSetaHorizontal(X2 + CardW + 4, X3 - 4, TopY + CardH div 2);

  DesenharCartaoARC('[C] Consequência', IfThen(L.Funcao <> '', 'Função: ' + L.Funcao, ''),
    L.Consequencia, X3, TopY, CardW, CardH, CorBadgeFuncao(L.Funcao, Escuro));

  LigTxt := '';
  for I := 0 to L.LigaSeA.Count - 1 do
  begin
    Dest := FCasoAtual.BuscarLinhaPorId(L.LigaSeA[I]);
    if Dest <> nil then
    begin
      if LigTxt <> '' then LigTxt := LigTxt + ', ';
      LigTxt := LigTxt + Format('#%d (%s)', [Dest.NumeroCurto, CortarUTF8Seguro(Dest.Resposta, 28)]);
    end;
  end;
  if LigTxt = '' then LigTxt := '(nenhuma ligação no grafo)';

  RBox := Rect(Margem, TopY + CardH + 14, W - Margem, H - 14);
  if RBox.Bottom - RBox.Top >= 52 then
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := CorCard;
    C.Pen.Style := psSolid;
    C.Pen.Color := CorBorda;
    C.Pen.Width := 1;
    C.RoundRect(RBox.Left, RBox.Top, RBox.Right, RBox.Bottom, 10, 10);

    C.Brush.Style := bsClear;
    C.Font.Size := Max(9, TamF - 1);
    C.Font.Style := [fsBold];
    C.Font.Color := CorTexto;
    C.TextOut(RBox.Left + 14, RBox.Top + 8, 'Liga-se a: ' + CortarUTF8Seguro(LigTxt, 140));

    C.Font.Style := [];
    C.Font.Color := CorTextoSec;
    TS := C.TextStyle;
    TS.Wordbreak := True;
    TS.SingleLine := False;
    TS.Clipping := True;
    C.TextRect(
      Rect(RBox.Left + 14, RBox.Top + 28, RBox.Right - 14, RBox.Bottom - 6),
      RBox.Left + 14, RBox.Top + 28,
      'Observações: ' + CortarUTF8Seguro(IfThen(Trim(L.Observacoes) <> '', L.Observacoes, '(nenhuma)'), 500),
      TS
    );
  end;
end;

procedure TFormPrincipal.SplitAnalisesMoved(Sender: TObject);
begin
  if FPnlAnalises.Visible and (FPnlAnalises.Width >= 200) then
  begin
    AjustarLimitesPaineisLaterais;
    FDoc.Configuracoes.LarguraAnalises := FPnlAnalises.Width;
    SalvarPreferenciasLocais(FDoc.Configuracoes);
    MarcarModificado(True);
  end;
end;

procedure TFormPrincipal.BtnAtualizarAnalisesClick(Sender: TObject);
begin
  AtualizarAnalises;
end;

procedure TFormPrincipal.BtnAddLinhaGrafoClick(Sender: TObject);
var
  WX, WY: Double;
begin
  if FCasoAtual = nil then Exit;
  FGrafo.ObterCentroVisivelWorld(WX, WY);
  GrafoCriarNo(FGrafo, WX, WY);
end;

procedure TFormPrincipal.BtnModoGrafoClick(Sender: TObject);
begin
  FGrafo.AlternarModoSolto;
  FDoc.Configuracoes.ModoGrafoSolto := FGrafo.ModoSolto;
  AtualizarEstadoBotoesGrafo;
  MarcarModificado(True);
end;

procedure TFormPrincipal.BtnReunirLinhaClick(Sender: TObject);
begin
  FGrafo.ReunirOuSoltarLinhaSelecionada;
  FDoc.Configuracoes.ModoGrafoSolto := FGrafo.ModoSolto;
  AtualizarEstadoBotoesGrafo;
  MarcarModificado(True);
end;

procedure TFormPrincipal.BtnRoteamentoGrafoClick(Sender: TObject);
begin
  FGrafo.AlternarRoteamentoOrtogonal;
  FDoc.Configuracoes.RoteamentoOrtogonal := FGrafo.RoteamentoOrtogonal;
  SalvarPreferenciasLocais(FDoc.Configuracoes);
  AtualizarEstadoBotoesGrafo;
end;

procedure TFormPrincipal.BtnTrajetoAutoGrafoClick(Sender: TObject);
begin
  if FGrafo.TrajetoAutomaticoSetaSelecionada then
  begin
    AtualizarEstadoBotoesGrafo;
    FStatusBar.SimpleText := 'Seta restaurada ao trajeto automático.';
  end
  else
    FStatusBar.SimpleText := 'Selecione uma seta com pontos manuais (ou dê duplo clique nela) para restaurar o trajeto automático.';
end;

procedure TFormPrincipal.GrafoEditarSeta(Sender: TObject; const OrigemId, DestinoId: string;
  Ligacao: TLigacaoVisual);
var
  Dlg: TForm;
  LblRot, LblCor, LblEsp: TLabel;
  EdtRot: TEdit;
  CboCor, CboEsp: TComboBox;
  BtnOk, BtnCan: TButton;
  Orig, Dest: TLinha;
  LV: TLigacaoVisual;
  SnapAnt, CorEscolhida: string;
  EspEscolhida: Integer;
begin
  if FCasoAtual = nil then Exit;
  Orig := FCasoAtual.BuscarLinhaPorId(OrigemId);
  Dest := FCasoAtual.BuscarLinhaPorId(DestinoId);
  if (Orig = nil) or (Dest = nil) then Exit;

  Dlg := TForm.Create(Self);
  try
    Dlg.Caption := Format('Editar seta #%d → #%d', [Orig.NumeroCurto, Dest.NumeroCurto]);
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 380;
    Dlg.ClientHeight := 225;

    LblRot := TLabel.Create(Dlg);
    LblRot.Parent := Dlg;
    LblRot.SetBounds(16, 16, 348, 18);
    LblRot.Caption := 'Rótulo opcional (ex.: liga-se a, produz, mantém):';

    EdtRot := TEdit.Create(Dlg);
    EdtRot.Parent := Dlg;
    EdtRot.SetBounds(16, 38, 348, 28);
    if Ligacao <> nil then EdtRot.Text := Ligacao.Rotulo;

    LblCor := TLabel.Create(Dlg);
    LblCor.Parent := Dlg;
    LblCor.SetBounds(16, 78, 165, 18);
    LblCor.Caption := 'Cor da seta:';

    CboCor := TComboBox.Create(Dlg);
    CboCor.Parent := Dlg;
    CboCor.Style := csDropDownList;
    CboCor.SetBounds(16, 100, 165, 28);
    CboCor.Items.Add('Padrão do tema');
    CboCor.Items.Add('Azul (#2F75FF)');
    CboCor.Items.Add('Verde (#2E9E5B)');
    CboCor.Items.Add('Laranja (#F59E0B)');
    CboCor.Items.Add('Vermelho (#DC2626)');
    CboCor.Items.Add('Roxo (#8B5CF6)');
    CboCor.ItemIndex := 0;
    if Ligacao <> nil then
    begin
      if SameText(Ligacao.CorHex, '#2F75FF') then CboCor.ItemIndex := 1
      else if SameText(Ligacao.CorHex, '#2E9E5B') then CboCor.ItemIndex := 2
      else if SameText(Ligacao.CorHex, '#F59E0B') then CboCor.ItemIndex := 3
      else if SameText(Ligacao.CorHex, '#DC2626') then CboCor.ItemIndex := 4
      else if SameText(Ligacao.CorHex, '#8B5CF6') then CboCor.ItemIndex := 5;
    end;

    LblEsp := TLabel.Create(Dlg);
    LblEsp.Parent := Dlg;
    LblEsp.SetBounds(199, 78, 165, 18);
    LblEsp.Caption := 'Espessura:';

    CboEsp := TComboBox.Create(Dlg);
    CboEsp.Parent := Dlg;
    CboEsp.Style := csDropDownList;
    CboEsp.SetBounds(199, 100, 165, 28);
    CboEsp.Items.Add('Padrão (2 px)');
    CboEsp.Items.Add('Fina (1 px)');
    CboEsp.Items.Add('Média (3 px)');
    CboEsp.Items.Add('Grossa (4 px)');
    CboEsp.Items.Add('Destaque (5 px)');
    CboEsp.ItemIndex := 0;
    if Ligacao <> nil then
    begin
      case Ligacao.Espessura of
        1: CboEsp.ItemIndex := 1;
        3: CboEsp.ItemIndex := 2;
        4: CboEsp.ItemIndex := 3;
        5: CboEsp.ItemIndex := 4;
      end;
    end;

    BtnOk := TButton.Create(Dlg);
    BtnOk.Parent := Dlg;
    BtnOk.Caption := 'Aplicar';
    BtnOk.ModalResult := mrOk;
    BtnOk.Default := True;
    BtnOk.SetBounds(168, 174, 94, 32);

    BtnCan := TButton.Create(Dlg);
    BtnCan.Parent := Dlg;
    BtnCan.Caption := 'Cancelar';
    BtnCan.ModalResult := mrCancel;
    BtnCan.Cancel := True;
    BtnCan.SetBounds(270, 174, 94, 32);

    AplicarTemaEmDialogo(Dlg);
    Dlg.ActiveControl := EdtRot;
    if Dlg.ShowModal = mrOk then
    begin
      case CboCor.ItemIndex of
        1: CorEscolhida := '#2F75FF';
        2: CorEscolhida := '#2E9E5B';
        3: CorEscolhida := '#F59E0B';
        4: CorEscolhida := '#DC2626';
        5: CorEscolhida := '#8B5CF6';
      else
        CorEscolhida := '';
      end;
      case CboEsp.ItemIndex of
        1: EspEscolhida := 1;
        2: EspEscolhida := 3;
        3: EspEscolhida := 4;
        4: EspEscolhida := 5;
      else
        EspEscolhida := 0;
      end;

      SnapAnt := FGrafo.CapturarSnapshotEstado;
      LV := Orig.ObterOuCriarLigacaoVisual(Dest.Id);
      LV.Rotulo := Trim(EdtRot.Text);
      LV.CorHex := CorEscolhida;
      LV.Espessura := EspEscolhida;
      Orig.LimparLigacaoVisualSePadrao(Dest.Id);
      FGrafo.InvalidarRotas;
      FGrafo.RegistrarUndoExterno(SnapAnt);
      FGrafo.Invalidate;
      MarcarModificado(True);
      AtualizarEstadoBotoesGrafo;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.BtnOrganizarAutoClick(Sender: TObject);
var
  Pt: TPoint;
begin
  if (FPopOrganizarGrafo = nil) or (FBtnOrganizarAuto = nil) then Exit;
  AtualizarEstadoBotoesGrafo;
  Pt := FBtnOrganizarAuto.Parent.ClientToScreen(Point(FBtnOrganizarAuto.Left, FBtnOrganizarAuto.Top + FBtnOrganizarAuto.Height));
  FPopOrganizarGrafo.PopUp(Pt.X, Pt.Y);
end;

procedure TFormPrincipal.MnuOrgEmCamadasClick(Sender: TObject);
begin
  FGrafo.OrganizarEmCamadas;
  AtualizarEstadoBotoesGrafo;
  FStatusBar.SimpleText := 'Grafo organizado em camadas (com suporte a retroalimentações).';
end;

procedure TFormPrincipal.MnuOrgLinhaRetaClick(Sender: TObject);
begin
  FGrafo.OrganizarLinhaReta;
  AtualizarEstadoBotoesGrafo;
  FStatusBar.SimpleText := 'Grafo organizado em linha reta (sequencial).';
end;

procedure TFormPrincipal.MnuOrgManterLivreClick(Sender: TObject);
begin
  FGrafo.ModoOrganizacao := mogLivre;
  AtualizarEstadoBotoesGrafo;
  FStatusBar.SimpleText := 'Modo livre ativo: posições manuais preservadas.';
end;

procedure TFormPrincipal.BtnAjustarTelaClick(Sender: TObject);
begin
  FGrafo.AjustarTela;
end;

procedure TFormPrincipal.BtnZoomInClick(Sender: TObject);
begin
  FGrafo.ZoomIn;
end;

procedure TFormPrincipal.BtnZoomOutClick(Sender: TObject);
begin
  FGrafo.ZoomOut;
end;

procedure TFormPrincipal.ChkSnapGradeChange(Sender: TObject);
begin
  FDoc.Configuracoes.SnapGrade := FChkSnapGrade.Checked;
  FGrafo.SnapGrade := FChkSnapGrade.Checked;
  SalvarPreferenciasLocais(FDoc.Configuracoes);
end;

procedure TFormPrincipal.ChkMinimapaChange(Sender: TObject);
begin
  FDoc.Configuracoes.MostrarMinimapa := FChkMinimapa.Checked;
  FGrafo.MostrarMinimapa := FChkMinimapa.Checked;
  SalvarPreferenciasLocais(FDoc.Configuracoes);
end;

procedure TFormPrincipal.BtnDesfazerClick(Sender: TObject);
begin
  FGrafo.Desfazer;
  FDoc.Configuracoes.ModoGrafoSolto := FGrafo.ModoSolto;
  AtualizarEstadoBotoesGrafo;
end;

procedure TFormPrincipal.BtnRefazerClick(Sender: TObject);
begin
  FGrafo.Refazer;
  FDoc.Configuracoes.ModoGrafoSolto := FGrafo.ModoSolto;
  AtualizarEstadoBotoesGrafo;
end;

procedure TFormPrincipal.CboFiltroCompGrafoChange(Sender: TObject);
begin
  if FAtualizandoUI then Exit;
  if (FCboFiltroCompGrafo.ItemIndex > 0) and
     (FCboFiltroCompGrafo.Items.Objects[FCboFiltroCompGrafo.ItemIndex] is TComportamento) then
    FGrafo.FiltroComportamentoId := TComportamento(FCboFiltroCompGrafo.Items.Objects[FCboFiltroCompGrafo.ItemIndex]).Id
  else
    FGrafo.FiltroComportamentoId := '';
end;

procedure TFormPrincipal.CboFiltroFaseGrafoChange(Sender: TObject);
begin
  if FAtualizandoUI then Exit;
  if FCboFiltroFaseGrafo.ItemIndex > 0 then
    FGrafo.FiltroFase := FCboFiltroFaseGrafo.Items[FCboFiltroFaseGrafo.ItemIndex]
  else
    FGrafo.FiltroFase := '';
end;

procedure TFormPrincipal.EdtFiltroGrafoChange(Sender: TObject);
begin
  FGrafo.TextoFiltro := FEdtFiltroGrafo.Text;
end;

procedure TFormPrincipal.GrafoSelecionarNo(Sender: TObject; Linha: TLinha);
begin
  if Linha <> nil then
    SincronizarSelecaoLinha(Linha)
  else
  begin
    AtualizarEstadoBotoesGrafo;
    FGrid.Invalidate;
  end;
end;

procedure TFormPrincipal.GrafoEditarNo(Sender: TObject; Linha: TLinha);
var
  SnapAnt: string;
  CriouComp: Boolean;
begin
  if (Linha = nil) or (FCasoAtual = nil) then Exit;
  SnapAnt := FGrafo.CapturarSnapshotEstado;
  CriouComp := False;
  if AbrirDialogoEditarLinha(Linha, False, CriouComp) then
  begin
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarTudo;
    SincronizarSelecaoLinha(Linha);
  end
  else if CriouComp then
  begin
    FGrafo.RegistrarUndoExterno(SnapAnt);
    AtualizarTudo;
  end;
end;

procedure TFormPrincipal.GrafoDuplicarNo(Sender: TObject; Linha: TLinha);
var
  Nova: TLinha;
begin
  if (FCasoAtual = nil) or (Linha = nil) then Exit;
  Nova := FGrafo.DuplicarLinhaSelecionada;
  if Nova <> nil then
  begin
    MarcarModificado(True);
    AtualizarTudo;
    SincronizarSelecaoLinha(Nova);
    FStatusBar.SimpleText := Format('Contingência #%d duplicada para #%d.', [Linha.NumeroCurto, Nova.NumeroCurto]);
  end;
end;

procedure TFormPrincipal.GrafoCriarNo(Sender: TObject; WorldX, WorldY: Double);
var
  L: TLinha;
  Pos: TPosicaoNo;
  SnapAnt: string;
  CriouComp: Boolean;
begin
  if FCasoAtual = nil then Exit;

  SnapAnt := FGrafo.CapturarSnapshotEstado;
  L := TLinha.Create;
  L.NumeroCurto := FCasoAtual.ProximoNumeroCurto;

  // Já nasce pré-filtrada pelo comportamento selecionado no filtro do grafo, se houver
  if (FGrafo.FiltroComportamentoId <> '') and
     (FCasoAtual.BuscarComportamentoPorId(FGrafo.FiltroComportamentoId) <> nil) then
    L.ComportamentoId := FGrafo.FiltroComportamentoId
  else if FCasoAtual.Comportamentos.Count = 1 then
    L.ComportamentoId := FCasoAtual.Comportamentos[0].Id;

  if Trim(FGrafo.FiltroFase) <> '' then
    L.Fase := FGrafo.FiltroFase;

  CriouComp := False;
  if AbrirDialogoEditarLinha(L, False, CriouComp) then
  begin
    L.RegistrarHistorico('Contingência criada no grafo');
    FCasoAtual.Linhas.Add(L);

    Pos := FCasoAtual.ObterOuCriarPosicao(L.Id);
    Pos.X := WorldX - Pos.Largura * 0.5;
    Pos.Y := WorldY - Pos.Altura * 0.5;
    if FGrafo.SnapGrade and (FGrafo.TamanhoGrade > 1) then
    begin
      Pos.X := Round(Pos.X / FGrafo.TamanhoGrade) * FGrafo.TamanhoGrade;
      Pos.Y := Round(Pos.Y / FGrafo.TamanhoGrade) * FGrafo.TamanhoGrade;
    end;
    if FGrafo.ModoSolto then
      FCasoAtual.GarantirPosicoesSoltasLinha(L.Id);

    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarTudo;
    SincronizarSelecaoLinha(L);
    FStatusBar.SimpleText := Format('Contingência #%d criada no grafo.', [L.NumeroCurto]);
  end
  else
  begin
    L.Free;
    if CriouComp then
    begin
      FGrafo.RegistrarUndoExterno(SnapAnt);
      AtualizarTudo;
    end
    else
      FGrafo.Invalidate;
  end;
end;

procedure TFormPrincipal.GrafoExcluirNo(Sender: TObject; Linha: TLinha);
var
  SnapAnt: string;
begin
  if (FCasoAtual = nil) or (Linha = nil) then Exit;
  if ConfirmarNaTela(
    'Excluir Contingência',
    Format('Confirma excluir a contingência #%d e todas as suas ligações?', [Linha.NumeroCurto]),
    'Excluir') then
  begin
    SnapAnt := FGrafo.CapturarSnapshotEstado;
    if FLinhaDiagramaId = Linha.Id then FLinhaDiagramaId := '';
    FCasoAtual.RemoverLinhaPorId(Linha.Id);
    FGrafo.LinhaSelecionada := nil;
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarTudo;
    FStatusBar.SimpleText := 'Contingência excluída.';
  end;
end;

procedure TFormPrincipal.GrafoAlterado(Sender: TObject);
begin
  FDoc.Configuracoes.ModoGrafoSolto := FGrafo.ModoSolto;
  MarcarModificado(True);
  AtualizarEstadoBotoesGrafo;
  AtualizarAnalises;
  FPaintDiagrama.Invalidate;
end;

procedure TFormPrincipal.GrafoEstruturaAlterada(Sender: TObject);
begin
  FDoc.Configuracoes.ModoGrafoSolto := FGrafo.ModoSolto;
  AtualizarTudo;
  if FGrafo.LinhaSelecionada <> nil then
    SincronizarSelecaoLinha(FGrafo.LinhaSelecionada);
end;

procedure TFormPrincipal.GrafoAviso(Sender: TObject; const Mensagem: string; EhCiclo: Boolean);
begin
  FStatusBar.SimpleText := Mensagem;
  if EhCiclo then
    AvisarNaTela('Aviso de Ciclo Funcional', Mensagem);
end;

procedure TFormPrincipal.SplitDireitoMoved(Sender: TObject);
begin
  if FPnlCaderno.Visible and (FPnlCaderno.Width >= 230) then
  begin
    AjustarLimitesPaineisLaterais;
    FDoc.Configuracoes.LarguraCaderno := FPnlCaderno.Width;
    SalvarPreferenciasLocais(FDoc.Configuracoes);
    MarcarModificado(True);
  end;
end;

procedure TFormPrincipal.LstCadernoDrawItem(Control: TWinControl; Index: Integer;
  ARect: TRect; State: TOwnerDrawState);
var
  C: TCanvas;
  Escuro, Sel: Boolean;
  Nota: TNotaCaderno;
  CorBg, CorTxt, CorSec, CorTipo, CorStatus, CorLinhaDiv, CorAcc: TColor;
  TxtTipo, TxtStatus, TxtRefs, Resumo: string;
  XCur, YTop, WBadge, HBadge: Integer;

  procedure PintarBadgeDiscreto(const TextoBadge: string; CorBase: TColor);
  var
    RB: TRect;
  begin
    C.Font.Size := Max(8, Font.Size - 2);
    C.Font.Style := [fsBold];
    WBadge := C.TextWidth(TextoBadge) + 12;
    HBadge := C.TextHeight(TextoBadge) + 4;
    RB := Rect(XCur, YTop, Min(ARect.Right - 6, XCur + WBadge), YTop + HBadge);
    C.Brush.Style := bsSolid;
    C.Brush.Color := CorBase;
    C.Pen.Style := psClear;
    C.RoundRect(RB.Left, RB.Top, RB.Right, RB.Bottom, 5, 5);
    C.Brush.Style := bsClear;
    C.Font.Color := CorTextoContraste(CorBase);
    C.TextOut(RB.Left + 6, RB.Top + 2, TextoBadge);
    Inc(XCur, WBadge + 6);
  end;

begin
  if (Index < 0) or (Index >= FLstCaderno.Items.Count) then Exit;
  if not (FLstCaderno.Items.Objects[Index] is TNotaCaderno) then Exit;

  Nota := TNotaCaderno(FLstCaderno.Items.Objects[Index]);
  C := FLstCaderno.Canvas;
  Escuro := FDoc.Configuracoes.TemaEscuro;
  Sel := odSelected in State;

  if Escuro then
  begin
    if Sel then CorBg := $004A3826 else CorBg := FLstCaderno.Color;
    CorTxt := $00F7F2ED;
    CorSec := $00BDB0A4;
    CorLinhaDiv := $0040372F;
    CorAcc := COR_DESTAQUE_ESCURO;
  end
  else
  begin
    if Sel then CorBg := $00FCEEE2 else CorBg := FLstCaderno.Color;
    CorTxt := $00241C16;
    CorSec := $006A5C4F;
    CorLinhaDiv := $00ECE5DD;
    CorAcc := COR_DESTAQUE_CLARO;
  end;

  if Nota.Tipo = 'hipotese_funcional' then CorTipo := $00B86622
  else if Nota.Tipo = 'ideia' then CorTipo := $008C547A
  else if Nota.Tipo = 'hipotese_tratamento' then CorTipo := $006E7F2A
  else CorTipo := $002B73B5;

  if Nota.Status = 'confirmada' then CorStatus := $0043883B
  else if Nota.Status = 'em_teste' then CorStatus := $002282C9
  else if Nota.Status = 'descartada' then CorStatus := $00727272
  else CorStatus := $00867768;

  C.Brush.Style := bsSolid;
  C.Brush.Color := CorBg;
  C.FillRect(ARect);

  if Sel then
  begin
    C.Brush.Color := CorAcc;
    C.FillRect(Rect(ARect.Left, ARect.Top, ARect.Left + 3, ARect.Bottom));
  end;

  XCur := ARect.Left + 10;
  YTop := ARect.Top + 6;
  TxtTipo := NomeTipoNotaAmigavel(Nota.Tipo);
  TxtStatus := NomeStatusNotaAmigavel(Nota.Status);

  PintarBadgeDiscreto(TxtTipo, CorTipo);
  PintarBadgeDiscreto(TxtStatus, CorStatus);

  if Nota.Referencias.Count > 0 then
  begin
    TxtRefs := CortarUTF8Seguro(Nota.Referencias.CommaText, 24);
    C.Brush.Style := bsClear;
    C.Font.Size := Max(8, Font.Size - 2);
    C.Font.Style := [fsBold];
    C.Font.Color := CorSec;
    if ARect.Right - C.TextWidth(TxtRefs) - 10 > XCur then
      C.TextOut(ARect.Right - C.TextWidth(TxtRefs) - 10, YTop + 2, TxtRefs);
  end;

  Resumo := StringReplace(Trim(Nota.Texto), LineEnding, ' ', [rfReplaceAll]);
  if Length(Resumo) > 64 then
    Resumo := CortarUTF8Seguro(Resumo, 64) + '…';

  C.Brush.Style := bsClear;
  C.Font.Size := Font.Size;
  C.Font.Style := [];
  C.Font.Color := CorTxt;
  DesenharTextoAC(C, ARect.Left + 10, ARect.Top + 29, Resumo);

  C.Pen.Style := psSolid;
  C.Pen.Width := 1;
  C.Pen.Color := CorLinhaDiv;
  C.Line(ARect.Left + 8, ARect.Bottom - 1, ARect.Right - 8, ARect.Bottom - 1);
end;

procedure TFormPrincipal.LstCadernoSelectionChange(Sender: TObject; User: Boolean);
var
  Nota: TNotaCaderno;
  I: Integer;
begin
  if FAtualizandoUI then Exit;
  if (FLstCaderno.ItemIndex < 0) or
     (not (FLstCaderno.Items.Objects[FLstCaderno.ItemIndex] is TNotaCaderno)) then
    Exit;

  Nota := TNotaCaderno(FLstCaderno.Items.Objects[FLstCaderno.ItemIndex]);
  FAtualizandoUI := True;
  try
    for I := Low(TIPOS_NOTA) to High(TIPOS_NOTA) do
      if TIPOS_NOTA[I] = Nota.Tipo then
      begin
        FCboTipoNota.ItemIndex := I;
        Break;
      end;

    for I := Low(STATUS_NOTA) to High(STATUS_NOTA) do
      if STATUS_NOTA[I] = Nota.Status then
      begin
        FCboStatusNota.ItemIndex := I;
        Break;
      end;

    FMemoNota.Text := Nota.Texto;
    if Nota.Referencias.Count > 0 then
      FLblRefsNota.Caption := 'Refs: ' + CortarUTF8Seguro(Nota.Referencias.CommaText, 36)
    else
      FLblRefsNota.Caption := 'Refs: —';
  finally
    FAtualizandoUI := False;
  end;
end;

procedure TFormPrincipal.MemoNotaChange(Sender: TObject);
var
  Refs: TStringList;
begin
  if FAtualizandoUI then Exit;
  Refs := TStringList.Create;
  try
    ExtrairReferenciasTexto(FMemoNota.Text, Refs);
    if Refs.Count > 0 then
      FLblRefsNota.Caption := 'Refs: ' + CortarUTF8Seguro(Refs.CommaText, 36)
    else
      FLblRefsNota.Caption := 'Refs: —';
  finally
    Refs.Free;
  end;
end;

procedure TFormPrincipal.BtnNovaNotaClick(Sender: TObject);
var
  Nota: TNotaCaderno;
begin
  if FCasoAtual = nil then Exit;
  if Trim(FMemoNota.Text) = '' then
  begin
    ShowMessage('Digite o texto da hipótese ou nota antes de adicionar.');
    FMemoNota.SetFocus;
    Exit;
  end;

  Nota := TNotaCaderno.Create;
  Nota.Tipo := TIPOS_NOTA[EnsureRange(FCboTipoNota.ItemIndex, 0, High(TIPOS_NOTA))];
  Nota.Status := STATUS_NOTA[EnsureRange(FCboStatusNota.ItemIndex, 0, High(STATUS_NOTA))];
  Nota.Texto := Trim(FMemoNota.Text);
  Nota.AtualizarReferenciasDoTexto;
  FCasoAtual.Notas.Add(Nota);

  MarcarModificado(True);
  AtualizarCaderno;
  FLstCaderno.ItemIndex := FLstCaderno.Items.Count - 1;
  FStatusBar.SimpleText := 'Nota adicionada ao Caderno de Hipóteses.';
end;

procedure TFormPrincipal.BtnSalvarNotaClick(Sender: TObject);
var
  Nota: TNotaCaderno;
begin
  if FCasoAtual = nil then Exit;
  if (FLstCaderno.ItemIndex < 0) or
     (not (FLstCaderno.Items.Objects[FLstCaderno.ItemIndex] is TNotaCaderno)) then
  begin
    BtnNovaNotaClick(nil);
    Exit;
  end;

  Nota := TNotaCaderno(FLstCaderno.Items.Objects[FLstCaderno.ItemIndex]);
  Nota.Tipo := TIPOS_NOTA[EnsureRange(FCboTipoNota.ItemIndex, 0, High(TIPOS_NOTA))];
  Nota.Status := STATUS_NOTA[EnsureRange(FCboStatusNota.ItemIndex, 0, High(STATUS_NOTA))];
  Nota.Texto := Trim(FMemoNota.Text);
  Nota.AtualizarReferenciasDoTexto;
  Nota.DataHora := DataHoraISOAtual;

  MarcarModificado(True);
  AtualizarCaderno;
  FStatusBar.SimpleText := 'Nota do caderno atualizada.';
end;

procedure TFormPrincipal.BtnExcluirNotaClick(Sender: TObject);
var
  Idx: Integer;
begin
  if FCasoAtual = nil then Exit;
  Idx := FLstCaderno.ItemIndex;
  if (Idx < 0) or (Idx >= FCasoAtual.Notas.Count) then Exit;

  if MessageDlg('Excluir nota', 'Deseja excluir a nota selecionada do Caderno de Hipóteses?',
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    FCasoAtual.Notas.Delete(Idx);
    FMemoNota.Clear;
    FLblRefsNota.Caption := 'Refs: —';
    MarcarModificado(True);
    AtualizarCaderno;
  end;
end;

{ === ABA 4: PINPOINTS & OBM (OBSERVAR -> INTERVIR -> OBSERVAR) === }

procedure TFormPrincipal.ConstruirAbaOBM;
var
  OrdemDet: Integer;

  procedure ConfigurarGridOBM(G: TStringGrid; const Titulos: array of string;
    const Larguras: array of Integer);
  var
    I: Integer;
    Col: TGridColumn;
  begin
    G.DefaultDrawing := False;
    G.FixedRows := 1;
    G.FixedCols := 1;
    G.DefaultRowHeight := 48;
    G.ScrollBars := ssAutoBoth;
    G.ShowHint := True;
    G.AutoFillColumns := False;
    G.Options := G.Options - [goEditing] + [
      goColSizing, goFixedColSizing, goSmoothScroll,
      goThumbTracking, goCellHints, goRowHighlight
    ];
    G.Columns.Clear;
    G.ColCount := 1;
    G.RowCount := 1;
    G.Cells[0, 0] := Titulos[0];
    G.ColWidths[0] := Larguras[0];
    for I := 1 to High(Titulos) do
    begin
      Col := G.Columns.Add;
      Col.Title.Caption := Titulos[I];
      Col.Width := Larguras[I];
    end;
    G.OnDrawCell := @OBMGridDrawCell;
    G.OnGetCellHint := @OBMGridGetCellHint;
    G.OnResize := @OBMGridResize;
    G.OnHeaderSized := @OBMGridHeaderSized;
  end;

  procedure AddSecaoDet(const Titulo: string);
  var
    Lbl: TLabel;
  begin
    Lbl := TLabel.Create(Self);
    Lbl.Parent := FPnlOBMPinDetConteudo;
    Lbl.Align := alTop;
    Lbl.Top := OrdemDet;
    Inc(OrdemDet, 10);
    Lbl.Caption := Titulo;
    Lbl.Font.Style := [fsBold];
    Lbl.BorderSpacing.Top := 12;
    Lbl.BorderSpacing.Bottom := 4;
  end;

  procedure AddRotuloDet(const Texto: string);
  var
    Lbl: TLabel;
  begin
    Lbl := TLabel.Create(Self);
    Lbl.Parent := FPnlOBMPinDetConteudo;
    Lbl.Align := alTop;
    Lbl.Top := OrdemDet;
    Inc(OrdemDet, 10);
    Lbl.Caption := Texto;
    Lbl.BorderSpacing.Top := 6;
    Lbl.BorderSpacing.Bottom := 2;
  end;

  function AddEditDet(const HintTxt: string): TEdit;
  begin
    Result := TEdit.Create(Self);
    Result.Parent := FPnlOBMPinDetConteudo;
    Result.Align := alTop;
    Result.Top := OrdemDet;
    Inc(OrdemDet, 10);
    Result.TextHint := HintTxt;
    Result.OnChange := @PinpointDetalheAlterado;
  end;

  function AddMemoDet(Altura: Integer): TMemo;
  begin
    Result := TMemo.Create(Self);
    Result.Parent := FPnlOBMPinDetConteudo;
    Result.Align := alTop;
    Result.Top := OrdemDet;
    Inc(OrdemDet, 10);
    Result.Height := Altura;
    Result.WordWrap := True;
    Result.ScrollBars := ssAutoVertical;
    Result.OnChange := @PinpointDetalheAlterado;
  end;

begin
  FTabOBM := TTabSheet.Create(FPages);
  FTabOBM.PageControl := FPages;
  FTabOBM.Caption := 'Pinpoints & OBM';

  // Banner discreto no topo (mesmo padrão da aba Análises e Grafo)
  FPnlBannerOBM := TPanel.Create(Self);
  FPnlBannerOBM.Parent := FTabOBM;
  FPnlBannerOBM.Align := alTop;
  FPnlBannerOBM.AutoSize := True;
  FPnlBannerOBM.BevelOuter := bvNone;

  FLblBannerOBM := TLabel.Create(Self);
  FLblBannerOBM.Parent := FPnlBannerOBM;
  FLblBannerOBM.Align := alTop;
  FLblBannerOBM.Alignment := taCenter;
  FLblBannerOBM.WordWrap := True;
  FLblBannerOBM.AutoSize := True;
  FLblBannerOBM.BorderSpacing.Around := 6;
  FLblBannerOBM.Caption := AVISO_OBM_DESCRITIVO;

  // Faixa superior com Undo/Redo e resumo quantitativo de OBM
  FFlowOBMTopo := TFlowPanel.Create(Self);
  FFlowOBMTopo.Parent := FTabOBM;
  FFlowOBMTopo.Align := alTop;
  FFlowOBMTopo.AutoSize := True;
  FFlowOBMTopo.AutoWrap := True;
  FFlowOBMTopo.BevelOuter := bvNone;
  FFlowOBMTopo.BorderSpacing.Around := 4;

  FBtnOBMDesfazer := CriarBotaoFlow(FFlowOBMTopo, 'Desfazer', 82, 27, @BtnDesfazerClick, False, 4);
  FBtnOBMDesfazer.BorderSpacing.Left := 6;
  FBtnOBMDesfazer.Hint := 'Desfazer última alteração (Ctrl+Z)';
  FBtnOBMDesfazer.ShowHint := True;

  FBtnOBMRefazer := CriarBotaoFlow(FFlowOBMTopo, 'Refazer', 78, 27, @BtnRefazerClick, False, 14);
  FBtnOBMRefazer.Hint := 'Refazer alteração desfeita (Ctrl+Y / Ctrl+Shift+Z)';
  FBtnOBMRefazer.ShowHint := True;

  FLblOBMResumo := TLabel.Create(Self);
  FLblOBMResumo.Parent := FFlowOBMTopo;
  FLblOBMResumo.AutoSize := True;
  FLblOBMResumo.BorderSpacing.Top := 7;
  FLblOBMResumo.Caption := '0 queixas  •  0 pinpoints (0 prioritários)  •  0 intervenções';

  // Sub-abas alinhadas ao roteiro OBSERVAR -> INTERVIR -> OBSERVAR
  FPagesOBM := TPageControl.Create(Self);
  FPagesOBM.Parent := FTabOBM;
  FPagesOBM.Align := alClient;
  FPagesOBM.OnChange := @PagesOBMChange;

  // --- SUB-ABA 1: QUEIXAS -> EVIDÊNCIAS -> MEDIDAS ---
  FTabOBMQueixas := TTabSheet.Create(FPagesOBM);
  FTabOBMQueixas.PageControl := FPagesOBM;
  FTabOBMQueixas.Caption := '1. Queixas → Evidências → Medidas';

  FFlowOBMQueixasTopo := TFlowPanel.Create(Self);
  FFlowOBMQueixasTopo.Parent := FTabOBMQueixas;
  FFlowOBMQueixasTopo.Align := alTop;
  FFlowOBMQueixasTopo.AutoSize := True;
  FFlowOBMQueixasTopo.AutoWrap := True;
  FFlowOBMQueixasTopo.BevelOuter := bvNone;
  FFlowOBMQueixasTopo.BorderSpacing.Around := 4;

  FBtnOBMAddQueixa := CriarBotaoFlow(FFlowOBMQueixasTopo, '+ Nova Queixa', 118, 28, @BtnOBMAddQueixaClick, True, 6);
  FBtnOBMAddQueixa.BorderSpacing.Left := 6;
  FBtnOBMEditQueixa := CriarBotaoFlow(FFlowOBMQueixasTopo, 'Editar...', 86, 28, @BtnOBMEditQueixaClick, False, 6);
  FBtnOBMDelQueixa := CriarBotaoFlow(FFlowOBMQueixasTopo, 'Excluir', 82, 28, @BtnOBMDelQueixaClick, False, 6);

  FGridOBMQueixas := TStringGrid.Create(Self);
  FGridOBMQueixas.Parent := FTabOBMQueixas;
  FGridOBMQueixas.Align := alClient;
  ConfigurarGridOBM(
    FGridOBMQueixas,
    ['#', 'Queixa / problema percebido', 'Evidência no caso / dossiê', 'O que poderia ser observado ou medido?'],
    [44, 260, 290, 340]
  );
  FGridOBMQueixas.OnDblClick := @GridOBMQueixasDblClick;

  // --- SUB-ABA 2: PINPOINTS & RECORTE PRIORITÁRIO ---
  FTabOBMPinpoints := TTabSheet.Create(FPagesOBM);
  FTabOBMPinpoints.PageControl := FPagesOBM;
  FTabOBMPinpoints.Caption := '2. Pinpoints & Recorte Prioritário';

  FPnlOBMPinCorpo := TPanel.Create(Self);
  FPnlOBMPinCorpo.Parent := FTabOBMPinpoints;
  FPnlOBMPinCorpo.Align := alClient;
  FPnlOBMPinCorpo.BevelOuter := bvNone;

  // Painel esquerdo: grade de pinpoints
  FPnlOBMPinLista := TPanel.Create(Self);
  FPnlOBMPinLista.Parent := FPnlOBMPinCorpo;
  FPnlOBMPinLista.Align := alLeft;
  FPnlOBMPinLista.Width := 430;
  FPnlOBMPinLista.Constraints.MinWidth := 280;
  FPnlOBMPinLista.BevelOuter := bvNone;

  FFlowOBMPinTopo := TFlowPanel.Create(Self);
  FFlowOBMPinTopo.Parent := FPnlOBMPinLista;
  FFlowOBMPinTopo.Align := alTop;
  FFlowOBMPinTopo.AutoSize := True;
  FFlowOBMPinTopo.AutoWrap := True;
  FFlowOBMPinTopo.BevelOuter := bvNone;
  FFlowOBMPinTopo.BorderSpacing.Around := 4;

  FBtnOBMAddPinpoint := CriarBotaoFlow(FFlowOBMPinTopo, '+ Pinpoint', 98, 28, @BtnOBMAddPinpointClick, True, 5);
  FBtnOBMAddPinpoint.BorderSpacing.Left := 6;
  FBtnOBMEditPinpoint := CriarBotaoFlow(FFlowOBMPinTopo, 'Editar', 74, 28, @BtnOBMEditPinpointClick, False, 5);
  FBtnOBMDupPinpoint := CriarBotaoFlow(FFlowOBMPinTopo, 'Duplicar', 82, 28, @BtnOBMDupPinpointClick, False, 5);
  FBtnOBMDelPinpoint := CriarBotaoFlow(FFlowOBMPinTopo, 'Remover', 82, 28, @BtnOBMDelPinpointClick, False, 5);

  FGridOBMPinpoints := TStringGrid.Create(Self);
  FGridOBMPinpoints.Parent := FPnlOBMPinLista;
  FGridOBMPinpoints.Align := alClient;
  ConfigurarGridOBM(
    FGridOBMPinpoints,
    ['Prior.', 'Pinpoint (comportamento / produto)', 'Pessoa / função', 'Medida possível'],
    [78, 250, 150, 170]
  );
  FGridOBMPinpoints.OnSelection := @GridOBMPinpointsSelection;
  FGridOBMPinpoints.OnDblClick := @GridOBMPinpointsDblClick;

  FSplitOBMPinpoints := TSplitter.Create(Self);
  FSplitOBMPinpoints.Parent := FPnlOBMPinCorpo;
  FSplitOBMPinpoints.Align := alLeft;
  FSplitOBMPinpoints.Width := 5;
  FSplitOBMPinpoints.MinSize := 260;
  FSplitOBMPinpoints.Left := 440;

  // Painel direito: detalhes/edição completa do pinpoint selecionado
  FPnlOBMPinDetalhe := TPanel.Create(Self);
  FPnlOBMPinDetalhe.Parent := FPnlOBMPinCorpo;
  FPnlOBMPinDetalhe.Align := alClient;
  FPnlOBMPinDetalhe.Constraints.MinWidth := 300;
  FPnlOBMPinDetalhe.BevelOuter := bvNone;

  FPnlOBMPinDetTopo := TPanel.Create(Self);
  FPnlOBMPinDetTopo.Parent := FPnlOBMPinDetalhe;
  FPnlOBMPinDetTopo.Align := alTop;
  FPnlOBMPinDetTopo.Height := 38;
  FPnlOBMPinDetTopo.BevelOuter := bvNone;

  FBtnOBMSalvarPinDet := CriarBotaoPlano(FPnlOBMPinDetTopo, 'Salvar detalhes', 0, 5, 120, 28, @BtnOBMSalvarPinDetClick, True);
  FBtnOBMSalvarPinDet.Align := alRight;
  FBtnOBMSalvarPinDet.Width := 120;
  FBtnOBMSalvarPinDet.BorderSpacing.Around := 5;

  FBtnOBMReverterPinDet := CriarBotaoPlano(FPnlOBMPinDetTopo, 'Reverter', 0, 5, 82, 28, @BtnOBMReverterPinDetClick, False);
  FBtnOBMReverterPinDet.Align := alRight;
  FBtnOBMReverterPinDet.Width := 82;
  FBtnOBMReverterPinDet.BorderSpacing.Top := 5;
  FBtnOBMReverterPinDet.BorderSpacing.Bottom := 5;
  FBtnOBMReverterPinDet.BorderSpacing.Right := 2;

  FLblOBMPinDetStatus := TLabel.Create(Self);
  FLblOBMPinDetStatus.Parent := FPnlOBMPinDetTopo;
  FLblOBMPinDetStatus.Align := alRight;
  FLblOBMPinDetStatus.Layout := tlCenter;
  FLblOBMPinDetStatus.BorderSpacing.Right := 8;
  FLblOBMPinDetStatus.Caption := '';

  FLblOBMPinDetTitulo := TLabel.Create(Self);
  FLblOBMPinDetTitulo.Parent := FPnlOBMPinDetTopo;
  FLblOBMPinDetTitulo.Align := alClient;
  FLblOBMPinDetTitulo.Layout := tlCenter;
  FLblOBMPinDetTitulo.BorderSpacing.Left := 10;
  FLblOBMPinDetTitulo.Font.Style := [fsBold];
  FLblOBMPinDetTitulo.Caption := 'Detalhes do Pinpoint';

  FScrollOBMPinDet := TScrollBox.Create(Self);
  FScrollOBMPinDet.Parent := FPnlOBMPinDetalhe;
  FScrollOBMPinDet.Align := alClient;
  FScrollOBMPinDet.BorderStyle := bsNone;
  FScrollOBMPinDet.AutoScroll := True;

  FPnlOBMPinDetConteudo := TPanel.Create(Self);
  FPnlOBMPinDetConteudo.Parent := FScrollOBMPinDet;
  FPnlOBMPinDetConteudo.Align := alTop;
  FPnlOBMPinDetConteudo.AutoSize := True;
  FPnlOBMPinDetConteudo.BevelOuter := bvNone;
  FPnlOBMPinDetConteudo.BorderSpacing.Around := 10;

  OrdemDet := 0;

  AddSecaoDet('1. Identificação do Pinpoint e Recorte Prioritário (OBM — Parte 1)');

  FChkPinPrioritario := TCheckBox.Create(Self);
  FChkPinPrioritario.Parent := FPnlOBMPinDetConteudo;
  FChkPinPrioritario.Align := alTop;
  FChkPinPrioritario.Top := OrdemDet;
  Inc(OrdemDet, 10);
  FChkPinPrioritario.Caption := '★ Marcar como Recorte Prioritário para Intervenção';
  FChkPinPrioritario.BorderSpacing.Top := 4;
  FChkPinPrioritario.BorderSpacing.Bottom := 4;
  FChkPinPrioritario.OnChange := @PinpointDetalheAlterado;

  AddRotuloDet('Descrição do pinpoint (comportamento ou produto mensurável):');
  FMemPinDescricao := AddMemoDet(54);

  AddRotuloDet('Pessoa / função envolvida:');
  FEdtPinPessoaFuncao := AddEditDet('Ex.: Coordenação clínica, recepção, analista de faturamento...');

  AddRotuloDet('Medida possível:');
  FEdtPinMedidaPossivel := AddEditDet('Ex.: % de documentos entregues em até 48h, número de atrasos/semana...');

  AddRotuloDet('Por que isso importa para o sistema (importância sistêmica):');
  FMemPinImportancia := AddMemoDet(54);

  AddRotuloDet('Justificativa da prioridade (relevância, controlabilidade, mensurabilidade, custo/risco, dependências):');
  FMemPinJustificativa := AddMemoDet(64);

  AddSecaoDet('2. Especificação do Alvo e Plano de Medição / Linha de Base (OBM — Parte 2, Passo 1)');

  AddRotuloDet('Definição operacional:');
  FMemPinDefOp := AddMemoDet(60);

  AddRotuloDet('Unidade de medida (frequência, %, duração, atraso, qualidade etc.):');
  FEdtPinUnidade := AddEditDet('Ex.: Porcentagem semanal (%), horas de atraso, contagem de erros...');

  AddRotuloDet('Fonte dos dados / quem registra:');
  FEdtPinFonteDados := AddEditDet('Ex.: Planilha de controle / supervisão administrativa...');

  AddRotuloDet('Frequência de coleta:');
  FEdtPinFrequencia := AddEditDet('Ex.: Diária, semanal (sextas-feiras), por atendimento...');

  AddRotuloDet('Linha de base necessária:');
  FMemPinLinhaBase := AddMemoDet(54);

  AddRotuloDet('Indicadores de contexto a acompanhar:');
  FMemPinIndicadoresCtx := AddMemoDet(54);

  AddSecaoDet('3. Critérios de Avaliação e Resultados Esperados (OBM — Parte 2, Passos 5 e 6)');

  AddRotuloDet('Critério de melhora (mudança clinicamente/organizacionalmente relevante):');
  FMemPinCriterioMelhora := AddMemoDet(54);

  AddRotuloDet('Manutenção da melhora (por quanto tempo precisa se manter):');
  FEdtPinManutencao := AddEditDet('Ex.: Pelo menos 4 semanas consecutivas após estabilização...');

  AddRotuloDet('Indicador de efeito colateral indesejado:');
  FMemPinEfeitoColateral := AddMemoDet(54);

  AddRotuloDet('Resultados esperados e critérios de refinamento (observar → intervir → observar → ajustar):');
  FMemPinResultadosEsp := AddMemoDet(70);
  FMemPinResultadosEsp.BorderSpacing.Bottom := 16;

  // --- SUB-ABA 3: TIMELINE A -> B -> A' ---
  FTabOBMTimeline := TTabSheet.Create(FPagesOBM);
  FTabOBMTimeline.PageControl := FPagesOBM;
  FTabOBMTimeline.Caption := '3. Timeline A → B → A''';

  FFlowOBMTimelineTopo := TFlowPanel.Create(Self);
  FFlowOBMTimelineTopo.Parent := FTabOBMTimeline;
  FFlowOBMTimelineTopo.Align := alTop;
  FFlowOBMTimelineTopo.AutoSize := True;
  FFlowOBMTimelineTopo.AutoWrap := True;
  FFlowOBMTimelineTopo.BevelOuter := bvNone;
  FFlowOBMTimelineTopo.BorderSpacing.Around := 4;

  FCboOBMPinpointTimeline := TComboBox.Create(Self);
  FCboOBMPinpointTimeline.Style := csDropDownList;
  FCboOBMPinpointTimeline.Width := 280;
  FCboOBMPinpointTimeline.OnChange := @CboOBMPinpointTimelineChange;
  FPnlGrupoOBMPinTimeline := CriarGrupoRotuloControle(
    FFlowOBMTimelineTopo, 'Pinpoint:', FCboOBMPinpointTimeline, FLblOBMPinTimeline
  );
  FPnlGrupoOBMPinTimeline.BorderSpacing.Left := 6;

  FBtnOBMAddEtapa := CriarBotaoFlow(FFlowOBMTimelineTopo, '+ Etapa', 86, 28, @BtnOBMAddEtapaClick, True, 5);
  FBtnOBMEditEtapa := CriarBotaoFlow(FFlowOBMTimelineTopo, 'Editar...', 84, 28, @BtnOBMEditEtapaClick, False, 5);
  FBtnOBMDelEtapa := CriarBotaoFlow(FFlowOBMTimelineTopo, 'Excluir', 78, 28, @BtnOBMDelEtapaClick, False, 8);
  FBtnOBMEtapaSubir := CriarBotaoFlow(FFlowOBMTimelineTopo, '↑ Subir', 76, 28, @BtnOBMEtapaSubirClick, False, 4);
  FBtnOBMEtapaDescer := CriarBotaoFlow(FFlowOBMTimelineTopo, '↓ Descer', 82, 28, @BtnOBMEtapaDescerClick, False, 10);
  FBtnOBMModeloTimeline := CriarBotaoFlow(FFlowOBMTimelineTopo, 'Modelo A → B → A''', 142, 28, @BtnOBMModeloTimelineClick, False, 6);
  FBtnOBMModeloTimeline.Hint := 'Adicionar as 4 fases padrão do roteiro OBM (A, B, B - Acompanhamento e A'')';
  FBtnOBMModeloTimeline.ShowHint := True;

  FGridOBMTimeline := TStringGrid.Create(Self);
  FGridOBMTimeline.Parent := FTabOBMTimeline;
  FGridOBMTimeline.Align := alClient;
  ConfigurarGridOBM(
    FGridOBMTimeline,
    ['#', 'Fase', 'Período', 'O que acontece?', 'Dados coletados', 'Responsável'],
    [44, 170, 125, 260, 220, 145]
  );
  FGridOBMTimeline.OnDblClick := @GridOBMTimelineDblClick;

  // --- SUB-ABA 4: PLANO DE INTERVENÇÃO ---
  FTabOBMIntervencao := TTabSheet.Create(FPagesOBM);
  FTabOBMIntervencao.PageControl := FPagesOBM;
  FTabOBMIntervencao.Caption := '4. Plano de Intervenção';

  FFlowOBMIntervTopo := TFlowPanel.Create(Self);
  FFlowOBMIntervTopo.Parent := FTabOBMIntervencao;
  FFlowOBMIntervTopo.Align := alTop;
  FFlowOBMIntervTopo.AutoSize := True;
  FFlowOBMIntervTopo.AutoWrap := True;
  FFlowOBMIntervTopo.BevelOuter := bvNone;
  FFlowOBMIntervTopo.BorderSpacing.Around := 4;

  FBtnOBMAddInterv := CriarBotaoFlow(FFlowOBMIntervTopo, '+ Componente', 124, 28, @BtnOBMAddIntervClick, True, 6);
  FBtnOBMAddInterv.BorderSpacing.Left := 6;
  FBtnOBMEditInterv := CriarBotaoFlow(FFlowOBMIntervTopo, 'Editar...', 86, 28, @BtnOBMEditIntervClick, False, 6);
  FBtnOBMDelInterv := CriarBotaoFlow(FFlowOBMIntervTopo, 'Excluir', 82, 28, @BtnOBMDelIntervClick, False, 6);

  FGridOBMIntervencoes := TStringGrid.Create(Self);
  FGridOBMIntervencoes.Parent := FTabOBMIntervencao;
  FGridOBMIntervencoes.Align := alClient;
  ConfigurarGridOBM(
    FGridOBMIntervencoes,
    ['#', 'Pinpoint vinculado', 'Componente da intervenção', 'Quem fará? (Responsável)', 'O que muda na contingência?', 'Verificação de integridade'],
    [44, 180, 220, 195, 240, 220]
  );
  FGridOBMIntervencoes.OnDblClick := @GridOBMIntervencoesDblClick;

  // --- SUB-ABA 5: ORGANOGRAMA FUNCIONAL (HIERARQUIA + FLUXOS) ---
  FTabOBMOrganograma := TTabSheet.Create(FPagesOBM);
  FTabOBMOrganograma.PageControl := FPagesOBM;
  FTabOBMOrganograma.Caption := '5. Organograma Funcional';

  FFlowOBMOrgTopo := TFlowPanel.Create(Self);
  FFlowOBMOrgTopo.Parent := FTabOBMOrganograma;
  FFlowOBMOrgTopo.Align := alTop;
  FFlowOBMOrgTopo.AutoSize := True;
  FFlowOBMOrgTopo.AutoWrap := True;
  FFlowOBMOrgTopo.BevelOuter := bvNone;
  FFlowOBMOrgTopo.BorderSpacing.Around := 4;

  FBtnOBMOrgAddNo := CriarBotaoFlow(FFlowOBMOrgTopo, '+ Nó', 78, 28, @BtnOBMOrgAddNoClick, True, 6);
  FBtnOBMOrgAddNo.BorderSpacing.Left := 6;
  FBtnOBMOrgAddNo.Hint := 'Adicionar Setor, Função ou Ator externo ao organograma';
  FBtnOBMOrgAddNo.ShowHint := True;

  FBtnOBMOrgConectar := CriarBotaoFlow(FFlowOBMOrgTopo, 'Conectar', 88, 28, @BtnOBMOrgConectarClick, False, 6);
  FBtnOBMOrgConectar.Hint := 'Conectar dois nós (clique na origem e depois no destino; Esc cancela)';
  FBtnOBMOrgConectar.ShowHint := True;

  FBtnOBMOrgEditar := CriarBotaoFlow(FFlowOBMOrgTopo, 'Editar...', 84, 28, @BtnOBMOrgEditarClick, False, 6);
  FBtnOBMOrgEditar.Hint := 'Editar nó ou seta selecionada (ou dê duplo clique)';
  FBtnOBMOrgEditar.ShowHint := True;

  FBtnOBMOrgRemover := CriarBotaoFlow(FFlowOBMOrgTopo, 'Remover', 84, 28, @BtnOBMOrgRemoverClick, False, 14);
  FBtnOBMOrgRemover.Hint := 'Remover nó ou seta selecionada (Delete)';
  FBtnOBMOrgRemover.ShowHint := True;

  FBtnOBMOrgOrganizar := CriarBotaoFlow(FFlowOBMOrgTopo, 'Organizar em camadas', 158, 28, @BtnOBMOrgOrganizarClick, False, 14);
  FBtnOBMOrgOrganizar.Hint := 'Auto-organizar o organograma em camadas hierárquicas sem sobreposição';
  FBtnOBMOrgOrganizar.ShowHint := True;

  FBtnOBMOrgZoomOut := CriarBotaoFlow(FFlowOBMOrgTopo, '-', 32, 28, @BtnOBMOrgZoomOutClick, False, 4);
  FBtnOBMOrgZoomOut.Hint := 'Reduzir zoom';
  FBtnOBMOrgZoomOut.ShowHint := True;

  FBtnOBMOrgZoomIn := CriarBotaoFlow(FFlowOBMOrgTopo, '+', 32, 28, @BtnOBMOrgZoomInClick, False, 6);
  FBtnOBMOrgZoomIn.Hint := 'Aumentar zoom';
  FBtnOBMOrgZoomIn.ShowHint := True;

  FBtnOBMOrgAjustar := CriarBotaoFlow(FFlowOBMOrgTopo, 'Ajustar tela', 98, 28, @BtnOBMOrgAjustarClick, False, 10);
  FBtnOBMOrgAjustar.Hint := 'Enquadrar todo o organograma na área visível';
  FBtnOBMOrgAjustar.ShowHint := True;

  FBtnOBMOrgGrade := CriarBotaoFlow(FFlowOBMOrgTopo, 'Grade', 68, 28, @BtnOBMOrgGradeClick, False, 6);
  FBtnOBMOrgGrade.Ativo := True;
  FBtnOBMOrgGrade.Hint := 'Exibir/ocultar grade de alinhamento';
  FBtnOBMOrgGrade.ShowHint := True;

  FPnlOBMOrgLegenda := TPanel.Create(Self);
  FPnlOBMOrgLegenda.Parent := FTabOBMOrganograma;
  FPnlOBMOrgLegenda.Align := alBottom;
  FPnlOBMOrgLegenda.Height := 34;
  FPnlOBMOrgLegenda.BevelOuter := bvNone;

  FPaintOBMOrgLegenda := TPaintBox.Create(Self);
  FPaintOBMOrgLegenda.Parent := FPnlOBMOrgLegenda;
  FPaintOBMOrgLegenda.Align := alClient;
  FPaintOBMOrgLegenda.OnPaint := @PaintOBMOrgLegendaPaint;

  FOrganogramaCanvas := TOrganogramaCanvas.Create(Self);
  FOrganogramaCanvas.Parent := FTabOBMOrganograma;
  FOrganogramaCanvas.Align := alClient;
  FOrganogramaCanvas.OnCapturarSnapshot := @OrganogramaCapturarSnapshot;
  FOrganogramaCanvas.OnRegistrarUndo := @OrganogramaRegistrarUndo;
  FOrganogramaCanvas.OnAlterado := @OrganogramaAlterado;
  FOrganogramaCanvas.OnSelecaoAlterada := @OrganogramaSelecaoAlterada;
  FOrganogramaCanvas.OnModoConectarAlterado := @OrganogramaModoConectarAlterado;
  FOrganogramaCanvas.OnEditarNo := @OrganogramaEditarNo;
  FOrganogramaCanvas.OnEditarAresta := @OrganogramaEditarAresta;
  FOrganogramaCanvas.OnCriarNoEm := @OrganogramaCriarNoEm;
  FOrganogramaCanvas.OnConectarNos := @OrganogramaConectarNos;
end;

procedure TFormPrincipal.AtualizarOBMResumoBarra;
var
  I, QtdPrior: Integer;
begin
  if FLblOBMResumo = nil then Exit;
  if FCasoAtual = nil then
  begin
    FLblOBMResumo.Caption := 'Nenhum caso selecionado';
    Exit;
  end;
  QtdPrior := 0;
  for I := 0 to FCasoAtual.Pinpoints.Count - 1 do
    if FCasoAtual.Pinpoints[I].Prioritario then
      Inc(QtdPrior);

  FLblOBMResumo.Caption := Format(
    '%d queixas  •  %d pinpoints (%d priorit.)  •  %d intervenções  •  Organograma: %d nós, %d fluxos',
    [FCasoAtual.QueixasOBM.Count, FCasoAtual.Pinpoints.Count, QtdPrior,
     FCasoAtual.IntervencoesOBM.Count,
     FCasoAtual.Organograma.Nos.Count, FCasoAtual.Organograma.Arestas.Count]
  );
end;

procedure TFormPrincipal.AtualizarOBM;
begin
  if FTabOBM = nil then Exit;
  AtualizarOBMQueixas;
  AtualizarOBMPinpoints;
  AtualizarOBMComboTimeline;
  AtualizarOBMTimeline;
  AtualizarOBMIntervencoes;
  AtualizarOBMOrganograma;
  AtualizarOBMResumoBarra;
end;

procedure TFormPrincipal.AtualizarOBMQueixas;
var
  I, RowAnt: Integer;
  Q: TQueixaOBM;
begin
  if FGridOBMQueixas = nil then Exit;
  RowAnt := FGridOBMQueixas.Row;
  FAtualizandoUI := True;
  try
    if (FCasoAtual = nil) or (FCasoAtual.QueixasOBM.Count = 0) then
    begin
      FGridOBMQueixas.RowCount := 1;
    end
    else
    begin
      FGridOBMQueixas.RowCount := FCasoAtual.QueixasOBM.Count + 1;
      for I := 0 to FCasoAtual.QueixasOBM.Count - 1 do
      begin
        Q := FCasoAtual.QueixasOBM[I];
        FGridOBMQueixas.Cells[0, I + 1] := IntToStr(I + 1);
        FGridOBMQueixas.Cells[1, I + 1] := Q.Queixa;
        FGridOBMQueixas.Cells[2, I + 1] := Q.Evidencia;
        FGridOBMQueixas.Cells[3, I + 1] := Q.ObservavelMedida;
      end;
      if (RowAnt >= 1) and (RowAnt < FGridOBMQueixas.RowCount) then
        FGridOBMQueixas.Row := RowAnt
      else
        FGridOBMQueixas.Row := 1;
    end;
  finally
    FAtualizandoUI := False;
  end;
  AjustarLayoutGridOBM(FGridOBMQueixas, [44, 260, 290, 340], True);
  AjustarAlturasLinhasGridOBM(FGridOBMQueixas);
  FGridOBMQueixas.Invalidate;
end;

procedure TFormPrincipal.AtualizarOBMPinpoints;
var
  I, RowSel: Integer;
  P: TPinpoint;
begin
  if FGridOBMPinpoints = nil then Exit;
  FAtualizandoUI := True;
  try
    if (FCasoAtual = nil) or (FCasoAtual.Pinpoints.Count = 0) then
    begin
      FGridOBMPinpoints.RowCount := 1;
      FPinpointSelOBMId := '';
    end
    else
    begin
      FGridOBMPinpoints.RowCount := FCasoAtual.Pinpoints.Count + 1;
      RowSel := 1;
      for I := 0 to FCasoAtual.Pinpoints.Count - 1 do
      begin
        P := FCasoAtual.Pinpoints[I];
        if P.Prioritario then
          FGridOBMPinpoints.Cells[0, I + 1] := '★ Prior.'
        else
          FGridOBMPinpoints.Cells[0, I + 1] := IntToStr(I + 1);
        FGridOBMPinpoints.Cells[1, I + 1] := P.Descricao;
        FGridOBMPinpoints.Cells[2, I + 1] := P.PessoaFuncao;
        FGridOBMPinpoints.Cells[3, I + 1] := P.MedidaPossivel;
        if P.Id = FPinpointSelOBMId then
          RowSel := I + 1;
      end;
      FGridOBMPinpoints.Row := RowSel;
      FPinpointSelOBMId := FCasoAtual.Pinpoints[RowSel - 1].Id;
    end;
  finally
    FAtualizandoUI := False;
  end;
  AjustarLayoutGridOBM(FGridOBMPinpoints, [78, 250, 150, 170], True);
  AjustarAlturasLinhasGridOBM(FGridOBMPinpoints);
  FGridOBMPinpoints.Invalidate;
  CarregarDetalhesPinpointSelecionado;
end;

procedure TFormPrincipal.AtualizarEstadoBotoesPinpointDet;
var
  TemPin: Boolean;
  Escuro: Boolean;
begin
  if FBtnOBMSalvarPinDet = nil then Exit;
  TemPin := ObterPinpointOBMSelecionado <> nil;
  FBtnOBMSalvarPinDet.Enabled := TemPin and FDetalhesPinpointSujos;
  FBtnOBMReverterPinDet.Enabled := TemPin and FDetalhesPinpointSujos;

  Escuro := (FDoc <> nil) and FDoc.Configuracoes.TemaEscuro;
  if not TemPin then
  begin
    FLblOBMPinDetStatus.Caption := '';
  end
  else if FDetalhesPinpointSujos then
  begin
    FLblOBMPinDetStatus.Caption := 'Alterações pendentes';
    if Escuro then FLblOBMPinDetStatus.Font.Color := $00FFD4A6
    else FLblOBMPinDetStatus.Font.Color := $009E4A08;
  end
  else
  begin
    FLblOBMPinDetStatus.Caption := 'Sincronizado';
    if Escuro then FLblOBMPinDetStatus.Font.Color := $00BDB0A4
    else FLblOBMPinDetStatus.Font.Color := $006A5C4F;
  end;
end;

procedure TFormPrincipal.CarregarDetalhesPinpointSelecionado;
var
  P: TPinpoint;
  Habilitado: Boolean;
  TituloCurto: string;
begin
  if FMemPinDescricao = nil then Exit;
  P := ObterPinpointOBMSelecionado;
  Habilitado := (P <> nil);

  FAtualizandoUI := True;
  try
    FDetalhesPinpointSujos := False;
    FChkPinPrioritario.Enabled := Habilitado;
    FMemPinDescricao.Enabled := Habilitado;
    FEdtPinPessoaFuncao.Enabled := Habilitado;
    FEdtPinMedidaPossivel.Enabled := Habilitado;
    FMemPinImportancia.Enabled := Habilitado;
    FMemPinJustificativa.Enabled := Habilitado;
    FMemPinDefOp.Enabled := Habilitado;
    FEdtPinUnidade.Enabled := Habilitado;
    FEdtPinFonteDados.Enabled := Habilitado;
    FEdtPinFrequencia.Enabled := Habilitado;
    FMemPinLinhaBase.Enabled := Habilitado;
    FMemPinIndicadoresCtx.Enabled := Habilitado;
    FMemPinCriterioMelhora.Enabled := Habilitado;
    FEdtPinManutencao.Enabled := Habilitado;
    FMemPinEfeitoColateral.Enabled := Habilitado;
    FMemPinResultadosEsp.Enabled := Habilitado;

    if P <> nil then
    begin
      TituloCurto := StringReplace(Trim(P.Descricao), LineEnding, ' ', [rfReplaceAll]);
      if Length(TituloCurto) > 46 then
        TituloCurto := CortarUTF8Seguro(TituloCurto, 46) + '…';
      if P.Prioritario then
        FLblOBMPinDetTitulo.Caption := '★ ' + IfThen(TituloCurto <> '', TituloCurto, 'Pinpoint sem descrição')
      else
        FLblOBMPinDetTitulo.Caption := IfThen(TituloCurto <> '', TituloCurto, 'Pinpoint sem descrição');

      FChkPinPrioritario.Checked := P.Prioritario;
      FMemPinDescricao.Text := P.Descricao;
      FEdtPinPessoaFuncao.Text := P.PessoaFuncao;
      FEdtPinMedidaPossivel.Text := P.MedidaPossivel;
      FMemPinImportancia.Text := P.ImportanciaSistema;
      FMemPinJustificativa.Text := P.JustificativaPrioridade;
      FMemPinDefOp.Text := P.DefinicaoOperacional;
      FEdtPinUnidade.Text := P.UnidadeMedida;
      FEdtPinFonteDados.Text := P.FonteDados;
      FEdtPinFrequencia.Text := P.FrequenciaColeta;
      FMemPinLinhaBase.Text := P.LinhaBase;
      FMemPinIndicadoresCtx.Text := P.IndicadoresContexto;
      FMemPinCriterioMelhora.Text := P.CriterioMelhora;
      FEdtPinManutencao.Text := P.ManutencaoMelhora;
      FMemPinEfeitoColateral.Text := P.IndicadorEfeitoColateral;
      FMemPinResultadosEsp.Text := P.ResultadosEsperados;
    end
    else
    begin
      FLblOBMPinDetTitulo.Caption := 'Selecione ou adicione um Pinpoint';
      FChkPinPrioritario.Checked := False;
      FMemPinDescricao.Clear;
      FEdtPinPessoaFuncao.Clear;
      FEdtPinMedidaPossivel.Clear;
      FMemPinImportancia.Clear;
      FMemPinJustificativa.Clear;
      FMemPinDefOp.Clear;
      FEdtPinUnidade.Clear;
      FEdtPinFonteDados.Clear;
      FEdtPinFrequencia.Clear;
      FMemPinLinhaBase.Clear;
      FMemPinIndicadoresCtx.Clear;
      FMemPinCriterioMelhora.Clear;
      FEdtPinManutencao.Clear;
      FMemPinEfeitoColateral.Clear;
      FMemPinResultadosEsp.Clear;
    end;
  finally
    FAtualizandoUI := False;
  end;
  AtualizarEstadoBotoesPinpointDet;
end;

function TFormPrincipal.SalvarDetalhesPinpointSeNecessario: Boolean;
var
  P: TPinpoint;
  SnapAnt: string;
begin
  Result := False;
  if not FDetalhesPinpointSujos then Exit;
  P := ObterPinpointOBMSelecionado;
  if (FCasoAtual = nil) or (P = nil) then
  begin
    FDetalhesPinpointSujos := False;
    AtualizarEstadoBotoesPinpointDet;
    Exit;
  end;

  SnapAnt := FGrafo.CapturarSnapshotEstado;
  P.Prioritario := FChkPinPrioritario.Checked;
  P.Descricao := Trim(FMemPinDescricao.Text);
  P.PessoaFuncao := Trim(FEdtPinPessoaFuncao.Text);
  P.MedidaPossivel := Trim(FEdtPinMedidaPossivel.Text);
  P.ImportanciaSistema := Trim(FMemPinImportancia.Text);
  P.JustificativaPrioridade := Trim(FMemPinJustificativa.Text);
  P.DefinicaoOperacional := Trim(FMemPinDefOp.Text);
  P.UnidadeMedida := Trim(FEdtPinUnidade.Text);
  P.FonteDados := Trim(FEdtPinFonteDados.Text);
  P.FrequenciaColeta := Trim(FEdtPinFrequencia.Text);
  P.LinhaBase := Trim(FMemPinLinhaBase.Text);
  P.IndicadoresContexto := Trim(FMemPinIndicadoresCtx.Text);
  P.CriterioMelhora := Trim(FMemPinCriterioMelhora.Text);
  P.ManutencaoMelhora := Trim(FEdtPinManutencao.Text);
  P.IndicadorEfeitoColateral := Trim(FMemPinEfeitoColateral.Text);
  P.ResultadosEsperados := Trim(FMemPinResultadosEsp.Text);

  FDetalhesPinpointSujos := False;
  FGrafo.RegistrarUndoExterno(SnapAnt);
  MarcarModificado(True);
  AtualizarEstadoBotoesGrafo;
  Result := True;
end;

procedure TFormPrincipal.AtualizarOBMComboTimeline;
var
  I, IdxSel: Integer;
  P: TPinpoint;
  Rotulo: string;
begin
  if FCboOBMPinpointTimeline = nil then Exit;
  FAtualizandoUI := True;
  try
    FCboOBMPinpointTimeline.Items.Clear;
    IdxSel := -1;
    if FCasoAtual <> nil then
    begin
      for I := 0 to FCasoAtual.Pinpoints.Count - 1 do
      begin
        P := FCasoAtual.Pinpoints[I];
        Rotulo := StringReplace(Trim(P.Descricao), LineEnding, ' ', [rfReplaceAll]);
        if Rotulo = '' then
          Rotulo := Format('(Pinpoint %d sem descrição)', [I + 1]);
        if Length(Rotulo) > 58 then
          Rotulo := CortarUTF8Seguro(Rotulo, 58) + '…';
        if P.Prioritario then
          Rotulo := '★ ' + Rotulo;
        FCboOBMPinpointTimeline.Items.AddObject(Rotulo, P);
        if P.Id = FPinpointSelOBMId then
          IdxSel := I;
      end;
    end;
    if (IdxSel < 0) and (FCboOBMPinpointTimeline.Items.Count > 0) then
    begin
      IdxSel := 0;
      FPinpointSelOBMId := FCasoAtual.Pinpoints[0].Id;
    end;
    FCboOBMPinpointTimeline.ItemIndex := IdxSel;
    AjustarLarguraCombo(FCboOBMPinpointTimeline, 220, 420);
  finally
    FAtualizandoUI := False;
  end;
end;

procedure TFormPrincipal.AtualizarOBMTimeline;
var
  P: TPinpoint;
  I, RowAnt: Integer;
  Et: TEtapaTimelineOBM;
begin
  if FGridOBMTimeline = nil then Exit;
  RowAnt := FGridOBMTimeline.Row;
  P := ObterPinpointOBMSelecionado;
  FAtualizandoUI := True;
  try
    if (P = nil) or (P.Timeline.Count = 0) then
    begin
      FGridOBMTimeline.RowCount := 1;
    end
    else
    begin
      FGridOBMTimeline.RowCount := P.Timeline.Count + 1;
      for I := 0 to P.Timeline.Count - 1 do
      begin
        Et := P.Timeline[I];
        FGridOBMTimeline.Cells[0, I + 1] := IntToStr(I + 1);
        FGridOBMTimeline.Cells[1, I + 1] := Et.Fase;
        FGridOBMTimeline.Cells[2, I + 1] := Et.Periodo;
        FGridOBMTimeline.Cells[3, I + 1] := Et.OQueAcontece;
        FGridOBMTimeline.Cells[4, I + 1] := Et.DadosColetados;
        FGridOBMTimeline.Cells[5, I + 1] := Et.Responsavel;
      end;
      if (RowAnt >= 1) and (RowAnt < FGridOBMTimeline.RowCount) then
        FGridOBMTimeline.Row := RowAnt
      else
        FGridOBMTimeline.Row := 1;
    end;
  finally
    FAtualizandoUI := False;
  end;
  AjustarLayoutGridOBM(FGridOBMTimeline, [44, 170, 125, 260, 220, 145], True);
  AjustarAlturasLinhasGridOBM(FGridOBMTimeline);
  FGridOBMTimeline.Invalidate;
end;

procedure TFormPrincipal.AtualizarOBMIntervencoes;
var
  I, RowAnt: Integer;
  Interv: TIntervencaoOBM;
  P: TPinpoint;
  RotPin: string;
begin
  if FGridOBMIntervencoes = nil then Exit;
  RowAnt := FGridOBMIntervencoes.Row;
  FAtualizandoUI := True;
  try
    if (FCasoAtual = nil) or (FCasoAtual.IntervencoesOBM.Count = 0) then
    begin
      FGridOBMIntervencoes.RowCount := 1;
    end
    else
    begin
      FGridOBMIntervencoes.RowCount := FCasoAtual.IntervencoesOBM.Count + 1;
      for I := 0 to FCasoAtual.IntervencoesOBM.Count - 1 do
      begin
        Interv := FCasoAtual.IntervencoesOBM[I];
        P := nil;
        if Interv.PinpointId <> '' then
          P := FCasoAtual.BuscarPinpointPorId(Interv.PinpointId);
        if P <> nil then
        begin
          RotPin := StringReplace(Trim(P.Descricao), LineEnding, ' ', [rfReplaceAll]);
          if Length(RotPin) > 44 then
            RotPin := CortarUTF8Seguro(RotPin, 44) + '…';
          if P.Prioritario then
            RotPin := '★ ' + RotPin;
        end
        else
          RotPin := '(Geral / sem vínculo)';

        FGridOBMIntervencoes.Cells[0, I + 1] := IntToStr(I + 1);
        FGridOBMIntervencoes.Cells[1, I + 1] := RotPin;
        FGridOBMIntervencoes.Cells[2, I + 1] := Interv.Componente;
        FGridOBMIntervencoes.Cells[3, I + 1] := Interv.Responsavel;
        FGridOBMIntervencoes.Cells[4, I + 1] := Interv.MudancaContingencia;
        FGridOBMIntervencoes.Cells[5, I + 1] := Interv.VerificacaoIntegridade;
      end;
      if (RowAnt >= 1) and (RowAnt < FGridOBMIntervencoes.RowCount) then
        FGridOBMIntervencoes.Row := RowAnt
      else
        FGridOBMIntervencoes.Row := 1;
    end;
  finally
    FAtualizandoUI := False;
  end;
  AjustarLayoutGridOBM(FGridOBMIntervencoes, [44, 180, 220, 195, 240, 220], True);
  AjustarAlturasLinhasGridOBM(FGridOBMIntervencoes);
  FGridOBMIntervencoes.Invalidate;
end;

function TFormPrincipal.ObterQueixaOBMSelecionada: TQueixaOBM;
var
  Idx: Integer;
begin
  Result := nil;
  if (FCasoAtual = nil) or (FGridOBMQueixas = nil) or (FGridOBMQueixas.Row < 1) then Exit;
  Idx := FGridOBMQueixas.Row - 1;
  if (Idx >= 0) and (Idx < FCasoAtual.QueixasOBM.Count) then
    Result := FCasoAtual.QueixasOBM[Idx];
end;

function TFormPrincipal.ObterPinpointOBMSelecionado: TPinpoint;
begin
  Result := nil;
  if (FCasoAtual = nil) or (FCasoAtual.Pinpoints.Count = 0) then Exit;
  if FPinpointSelOBMId <> '' then
    Result := FCasoAtual.BuscarPinpointPorId(FPinpointSelOBMId);
  if (Result = nil) and (FGridOBMPinpoints <> nil) and (FGridOBMPinpoints.Row >= 1) and
     (FGridOBMPinpoints.Row - 1 < FCasoAtual.Pinpoints.Count) then
    Result := FCasoAtual.Pinpoints[FGridOBMPinpoints.Row - 1];
end;

function TFormPrincipal.ObterEtapaTimelineSelecionada: TEtapaTimelineOBM;
var
  P: TPinpoint;
  Idx: Integer;
begin
  Result := nil;
  P := ObterPinpointOBMSelecionado;
  if (P = nil) or (FGridOBMTimeline = nil) or (FGridOBMTimeline.Row < 1) then Exit;
  Idx := FGridOBMTimeline.Row - 1;
  if (Idx >= 0) and (Idx < P.Timeline.Count) then
    Result := P.Timeline[Idx];
end;

function TFormPrincipal.ObterIntervencaoOBMSelecionada: TIntervencaoOBM;
var
  Idx: Integer;
begin
  Result := nil;
  if (FCasoAtual = nil) or (FGridOBMIntervencoes = nil) or (FGridOBMIntervencoes.Row < 1) then Exit;
  Idx := FGridOBMIntervencoes.Row - 1;
  if (Idx >= 0) and (Idx < FCasoAtual.IntervencoesOBM.Count) then
    Result := FCasoAtual.IntervencoesOBM[Idx];
end;

procedure TFormPrincipal.PagesOBMChange(Sender: TObject);
begin
  if FAtualizandoUI then Exit;
  if SalvarDetalhesPinpointSeNecessario then
    AtualizarOBM
  else
  begin
    AtualizarOBMComboTimeline;
    AtualizarOBMTimeline;
  end;
  AjustarTodosGridsOBM;
end;

procedure TFormPrincipal.AjustarLayoutGridOBM(G: TStringGrid;
  const LargurasBase: array of Integer; ExpandirParaLargura: Boolean);
var
  I, ColCount, SomaMin, SomaFlex, LargDisp, Extra, AddCol, Resto, WHeader: Integer;
  LargMin: array of Integer;
  Titulo: string;
begin
  if (G = nil) or FAjustandoGridOBM then Exit;
  ColCount := G.ColCount;
  if (ColCount <= 0) or (Length(LargurasBase) < ColCount) then Exit;

  FAjustandoGridOBM := True;
  try
    SetLength(LargMin, ColCount);
    Canvas.Font.Assign(G.TitleFont);
    Canvas.Font.Style := [fsBold];

    SomaMin := 0;
    SomaFlex := 0;
    for I := 0 to ColCount - 1 do
    begin
      if I < G.FixedCols then
        Titulo := G.Cells[I, 0]
      else if (I - G.FixedCols >= 0) and (I - G.FixedCols < G.Columns.Count) then
        Titulo := G.Columns[I - G.FixedCols].Title.Caption
      else
        Titulo := '';

      WHeader := Canvas.TextWidth(Titulo) + 26;
      LargMin[I] := Max(LargurasBase[I], WHeader);
      if (G = FGridOBMPinpoints) and (I = 0) then
        LargMin[I] := Max(LargMin[I], Canvas.TextWidth('★ Prior.') + 24);

      Inc(SomaMin, LargMin[I]);
      if I >= G.FixedCols then
        Inc(SomaFlex, LargMin[I]);
    end;

    G.RowHeights[0] := Max(34, Canvas.TextHeight('Ag') + 14);

    if ExpandirParaLargura and (G.ClientWidth > 40) then
    begin
      LargDisp := G.ClientWidth - 20;
      if (LargDisp > SomaMin) and (SomaFlex > 0) then
      begin
        Extra := LargDisp - SomaMin;
        Resto := Extra;
        for I := G.FixedCols to ColCount - 1 do
        begin
          if I = ColCount - 1 then
            AddCol := Resto
          else
          begin
            AddCol := (Extra * LargMin[I]) div SomaFlex;
            Dec(Resto, AddCol);
          end;
          Inc(LargMin[I], Max(0, AddCol));
        end;
      end;
    end;

    G.BeginUpdate;
    try
      for I := 0 to G.FixedCols - 1 do
        G.ColWidths[I] := LargMin[I];
      for I := 0 to G.Columns.Count - 1 do
        if (I + G.FixedCols) < ColCount then
          G.Columns[I].Width := LargMin[I + G.FixedCols];
    finally
      G.EndUpdate;
    end;
  finally
    FAjustandoGridOBM := False;
  end;
end;

procedure TFormPrincipal.AjustarAlturasLinhasGridOBM(G: TStringGrid);
var
  R, C, LinhasCel, MaxLinhas, AltLinhaTxt, AltMin, AltMax, LargDisp: Integer;
begin
  if G = nil then Exit;

  Canvas.Font.Assign(G.Font);
  AltLinhaTxt := Max(14, Canvas.TextHeight('Ag') + 2);
  AltMin := G.DefaultRowHeight;
  AltMax := Max(AltMin, AltLinhaTxt * 7 + 14);

  G.BeginUpdate;
  try
    for R := 1 to G.RowCount - 1 do
    begin
      MaxLinhas := 1;
      for C := 1 to G.ColCount - 1 do
      begin
        if Trim(G.Cells[C, R]) = '' then Continue;
        LargDisp := Max(40, G.ColWidths[C] - 20);
        LinhasCel := CalcularLinhasQuebradasTexto(Canvas, G.Cells[C, R], LargDisp);
        if LinhasCel > MaxLinhas then
          MaxLinhas := LinhasCel;
      end;
      G.RowHeights[R] := EnsureRange(MaxLinhas * AltLinhaTxt + 12, AltMin, AltMax);
    end;
  finally
    G.EndUpdate;
  end;
end;

procedure TFormPrincipal.AjustarTodosGridsOBM;
begin
  if FGridOBMQueixas <> nil then
  begin
    AjustarLayoutGridOBM(FGridOBMQueixas, [44, 260, 290, 340], True);
    AjustarAlturasLinhasGridOBM(FGridOBMQueixas);
  end;
  if FGridOBMPinpoints <> nil then
  begin
    AjustarLayoutGridOBM(FGridOBMPinpoints, [78, 250, 150, 170], True);
    AjustarAlturasLinhasGridOBM(FGridOBMPinpoints);
  end;
  if FGridOBMTimeline <> nil then
  begin
    AjustarLayoutGridOBM(FGridOBMTimeline, [44, 170, 125, 260, 220, 145], True);
    AjustarAlturasLinhasGridOBM(FGridOBMTimeline);
  end;
  if FGridOBMIntervencoes <> nil then
  begin
    AjustarLayoutGridOBM(FGridOBMIntervencoes, [44, 180, 220, 195, 240, 220], True);
    AjustarAlturasLinhasGridOBM(FGridOBMIntervencoes);
  end;
end;

procedure TFormPrincipal.OBMGridResize(Sender: TObject);
var
  G: TStringGrid;
begin
  if FAjustandoGridOBM or not (Sender is TStringGrid) then Exit;
  G := TStringGrid(Sender);
  if G = FGridOBMQueixas then
    AjustarLayoutGridOBM(G, [44, 260, 290, 340], True)
  else if G = FGridOBMPinpoints then
    AjustarLayoutGridOBM(G, [78, 250, 150, 170], True)
  else if G = FGridOBMTimeline then
    AjustarLayoutGridOBM(G, [44, 170, 125, 260, 220, 145], True)
  else if G = FGridOBMIntervencoes then
    AjustarLayoutGridOBM(G, [44, 180, 220, 195, 240, 220], True);
  AjustarAlturasLinhasGridOBM(G);
end;

procedure TFormPrincipal.OBMGridHeaderSized(Sender: TObject; IsColumn: Boolean; Index: Integer);
begin
  if IsColumn and (Sender is TStringGrid) then
    AjustarAlturasLinhasGridOBM(TStringGrid(Sender));
end;

procedure TFormPrincipal.OBMGridDrawCell(Sender: TObject; aCol, aRow: Integer;
  aRect: TRect; aState: TGridDrawState);
var
  G: TStringGrid;
  C: TCanvas;
  Escuro, LinhaSel, EhPrior: Boolean;
  CorBg, CorAcc: TColor;
  Txt: string;
  RTexto, RPill: TRect;
  TS: TTextStyle;
  ColIdx: Integer;
begin
  if not (Sender is TStringGrid) then Exit;
  G := TStringGrid(Sender);
  C := G.Canvas;
  Escuro := (FDoc <> nil) and FDoc.Configuracoes.TemaEscuro;
  if Escuro then CorAcc := COR_DESTAQUE_ESCURO else CorAcc := COR_DESTAQUE_CLARO;

  if aRow = 0 then
  begin
    if aCol < G.FixedCols then
      Txt := G.Cells[aCol, 0]
    else
    begin
      ColIdx := aCol - G.FixedCols;
      if (ColIdx >= 0) and (ColIdx < G.Columns.Count) then
        Txt := G.Columns[ColIdx].Title.Caption
      else
        Txt := G.Cells[aCol, 0];
    end;

    C.Brush.Style := bsSolid;
    C.Brush.Color := G.FixedColor;
    C.FillRect(aRect);
    C.Font.Assign(G.TitleFont);
    C.Font.Style := [fsBold];
    C.Font.Color := G.Font.Color;
    RTexto := Rect(aRect.Left + 8, aRect.Top + 4, aRect.Right - 6, aRect.Bottom - 4);
    TS := C.TextStyle;
    TS.Layout := tlCenter;
    TS.SingleLine := (C.TextWidth(Txt) <= Max(10, RTexto.Right - RTexto.Left));
    TS.Wordbreak := not TS.SingleLine;
    TS.Clipping := True;
    C.Brush.Style := bsClear;
    C.TextRect(RTexto, RTexto.Left, RTexto.Top, Txt, TS);
    Exit;
  end;

  LinhaSel := (aRow = G.Row);
  if LinhaSel then
  begin
    if Escuro then CorBg := $004A3826 else CorBg := $00FCEEE2;
  end
  else if aCol < G.FixedCols then
    CorBg := G.FixedColor
  else if (aRow mod 2) = 0 then
    CorBg := G.AlternateColor
  else
    CorBg := G.Color;

  C.Brush.Style := bsSolid;
  C.Brush.Color := CorBg;
  C.FillRect(aRect);

  if LinhaSel and (aCol = 0) then
  begin
    C.Brush.Color := CorAcc;
    C.FillRect(Rect(aRect.Left, aRect.Top, aRect.Left + 4, aRect.Bottom));
  end;

  // Destaque visual (pílula) para Pinpoint prioritário na coluna 0
  EhPrior := (G = FGridOBMPinpoints) and (aCol = 0) and (FCasoAtual <> nil) and
             (aRow - 1 >= 0) and (aRow - 1 < FCasoAtual.Pinpoints.Count) and
             FCasoAtual.Pinpoints[aRow - 1].Prioritario;
  if EhPrior then
  begin
    RPill := Rect(aRect.Left + 7, aRect.Top + Max(4, (aRect.Height - 22) div 2),
                  aRect.Right - 5, aRect.Bottom - Max(4, (aRect.Height - 22) div 2));
    C.Brush.Style := bsSolid;
    C.Brush.Color := CorAcc;
    C.Pen.Style := psClear;
    C.RoundRect(RPill.Left, RPill.Top, RPill.Right, RPill.Bottom, 6, 6);
    C.Font.Assign(G.Font);
    C.Font.Size := Max(8, G.Font.Size - 1);
    C.Font.Style := [fsBold];
    C.Font.Color := CorTextoContraste(CorAcc);
    TS := C.TextStyle;
    TS.Alignment := taCenter;
    TS.Layout := tlCenter;
    TS.SingleLine := True;
    TS.Clipping := True;
    C.Brush.Style := bsClear;
    C.TextRect(RPill, RPill.Left, RPill.Top, '★ Prior.', TS);
    Exit;
  end;

  Txt := G.Cells[aCol, aRow];
  C.Font.Assign(G.Font);
  C.Font.Color := G.Font.Color;
  RTexto := Rect(aRect.Left + 9, aRect.Top + 5, aRect.Right - 8, aRect.Bottom - 5);
  TS := C.TextStyle;
  TS.Wordbreak := (aCol > 0);
  TS.SingleLine := (aCol = 0);
  if aCol = 0 then
  begin
    TS.Alignment := taCenter;
    TS.Layout := tlCenter;
  end
  else
  begin
    TS.Alignment := taLeftJustify;
    TS.Layout := tlTop;
  end;
  TS.Clipping := True;
  C.Brush.Style := bsClear;
  C.TextRect(RTexto, RTexto.Left, RTexto.Top, Txt, TS);
end;

procedure TFormPrincipal.OBMGridGetCellHint(Sender: TObject; ACol, ARow: Integer;
  var HintText: string);
var
  G: TStringGrid;
  ColIdx: Integer;
begin
  if not (Sender is TStringGrid) then Exit;
  G := TStringGrid(Sender);
  if ARow = 0 then
  begin
    if ACol < G.FixedCols then
      HintText := G.Cells[ACol, 0]
    else
    begin
      ColIdx := ACol - G.FixedCols;
      if (ColIdx >= 0) and (ColIdx < G.Columns.Count) then
        HintText := G.Columns[ColIdx].Title.Caption
      else
        HintText := '';
    end;
  end
  else if (ARow >= 1) and (ARow < G.RowCount) and (ACol >= 0) and (ACol < G.ColCount) then
    HintText := G.Cells[ACol, ARow]
  else
    HintText := '';
end;

{ --- Queixas -> Evidências -> Medidas --- }

function TFormPrincipal.AbrirDialogoQueixaOBM(Q: TQueixaOBM; Novo: Boolean): Boolean;
var
  Dlg: TForm;
  Lbl1, Lbl2, Lbl3: TLabel;
  MemQueixa, MemEvid, MemMed: TMemo;
  BtnCancel, BtnOK: TButton;
begin
  Result := False;
  if Q = nil then Exit;

  Dlg := TForm.CreateNew(Self);
  try
    if Novo then
      Dlg.Caption := 'Nova Queixa → Evidência → Medida'
    else
      Dlg.Caption := 'Editar Queixa → Evidência → Medida';
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 560;
    Dlg.ClientHeight := 410;

    Lbl1 := TLabel.Create(Dlg);
    Lbl1.Parent := Dlg;
    Lbl1.SetBounds(16, 14, 528, 20);
    Lbl1.Caption := 'Queixa / problema percebido (formulação inicial):';

    MemQueixa := TMemo.Create(Dlg);
    MemQueixa.Parent := Dlg;
    MemQueixa.SetBounds(16, 36, 528, 84);
    MemQueixa.WordWrap := True;
    MemQueixa.ScrollBars := ssAutoVertical;
    MemQueixa.Text := Q.Queixa;

    Lbl2 := TLabel.Create(Dlg);
    Lbl2.Parent := Dlg;
    Lbl2.SetBounds(16, 130, 528, 20);
    Lbl2.Caption := 'Evidência no caso / dossiê (fatos, entrevistas, registros, reuniões):';

    MemEvid := TMemo.Create(Dlg);
    MemEvid.Parent := Dlg;
    MemEvid.SetBounds(16, 152, 528, 92);
    MemEvid.WordWrap := True;
    MemEvid.ScrollBars := ssAutoVertical;
    MemEvid.Text := Q.Evidencia;

    Lbl3 := TLabel.Create(Dlg);
    Lbl3.Parent := Dlg;
    Lbl3.SetBounds(16, 254, 528, 20);
    Lbl3.Caption := 'O que poderia ser observado ou medido? (tradução para observável):';

    MemMed := TMemo.Create(Dlg);
    MemMed.Parent := Dlg;
    MemMed.SetBounds(16, 276, 528, 76);
    MemMed.WordWrap := True;
    MemMed.ScrollBars := ssAutoVertical;
    MemMed.Text := Q.ObservavelMedida;

    BtnCancel := CriarBotaoModal(Dlg, 'Cancelar', 348, 366, 94, 30, nil);
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Cancel := True;

    BtnOK := CriarBotaoModal(Dlg, 'Salvar', 450, 366, 94, 30, nil);
    BtnOK.ModalResult := mrOK;
    BtnOK.Default := True;

    AplicarTemaEmDialogo(Dlg);

    repeat
      if Dlg.ShowModal <> mrOK then Exit;
      if Trim(MemQueixa.Text) = '' then
      begin
        AvisarNaTela('Campo obrigatório', 'Descreva a queixa ou o problema percebido antes de salvar.');
        MemQueixa.SetFocus;
      end
      else
      begin
        Q.Queixa := Trim(MemQueixa.Text);
        Q.Evidencia := Trim(MemEvid.Text);
        Q.ObservavelMedida := Trim(MemMed.Text);
        Result := True;
        Exit;
      end;
    until False;
  finally
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.BtnOBMAddQueixaClick(Sender: TObject);
var
  Q: TQueixaOBM;
  SnapAnt: string;
begin
  if FCasoAtual = nil then Exit;
  SalvarDetalhesPinpointSeNecessario;
  Q := TQueixaOBM.Create;
  if AbrirDialogoQueixaOBM(Q, True) then
  begin
    SnapAnt := FGrafo.CapturarSnapshotEstado;
    FCasoAtual.QueixasOBM.Add(Q);
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarOBMQueixas;
    AtualizarOBMResumoBarra;
    AtualizarEstadoBotoesGrafo;
    if FGridOBMQueixas.RowCount > 1 then
      FGridOBMQueixas.Row := FGridOBMQueixas.RowCount - 1;
    FStatusBar.SimpleText := 'Queixa OBM adicionada.';
  end
  else
    Q.Free;
end;

procedure TFormPrincipal.BtnOBMEditQueixaClick(Sender: TObject);
var
  Q: TQueixaOBM;
  SnapAnt: string;
begin
  Q := ObterQueixaOBMSelecionada;
  if (FCasoAtual = nil) or (Q = nil) then Exit;
  SalvarDetalhesPinpointSeNecessario;
  SnapAnt := FGrafo.CapturarSnapshotEstado;
  if AbrirDialogoQueixaOBM(Q, False) then
  begin
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarOBMQueixas;
    AtualizarEstadoBotoesGrafo;
    FStatusBar.SimpleText := 'Queixa OBM atualizada.';
  end;
end;

procedure TFormPrincipal.BtnOBMDelQueixaClick(Sender: TObject);
var
  Q: TQueixaOBM;
  SnapAnt: string;
begin
  Q := ObterQueixaOBMSelecionada;
  if (FCasoAtual = nil) or (Q = nil) then Exit;
  if ConfirmarNaTela('Excluir Queixa', 'Deseja excluir a queixa OBM selecionada?', 'Excluir') then
  begin
    SalvarDetalhesPinpointSeNecessario;
    SnapAnt := FGrafo.CapturarSnapshotEstado;
    FCasoAtual.RemoverQueixaOBMPorId(Q.Id);
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarOBMQueixas;
    AtualizarOBMResumoBarra;
    AtualizarEstadoBotoesGrafo;
    FStatusBar.SimpleText := 'Queixa OBM excluída.';
  end;
end;

procedure TFormPrincipal.GridOBMQueixasDblClick(Sender: TObject);
begin
  BtnOBMEditQueixaClick(Sender);
end;

{ --- Pinpoints & Recorte Prioritário --- }

procedure TFormPrincipal.BtnOBMAddPinpointClick(Sender: TObject);
var
  P: TPinpoint;
  SnapAnt: string;
begin
  if FCasoAtual = nil then Exit;
  SalvarDetalhesPinpointSeNecessario;
  SnapAnt := FGrafo.CapturarSnapshotEstado;

  P := TPinpoint.Create;
  P.Descricao := Format('Novo pinpoint %d', [FCasoAtual.Pinpoints.Count + 1]);
  FCasoAtual.Pinpoints.Add(P);
  FPinpointSelOBMId := P.Id;

  FGrafo.RegistrarUndoExterno(SnapAnt);
  MarcarModificado(True);
  AtualizarOBM;
  AtualizarEstadoBotoesGrafo;
  if FMemPinDescricao.CanFocus then
  begin
    FMemPinDescricao.SetFocus;
    FMemPinDescricao.SelectAll;
  end;
  FStatusBar.SimpleText := 'Novo pinpoint adicionado. Edite os detalhes à direita e clique em "Salvar detalhes".';
end;

procedure TFormPrincipal.BtnOBMEditPinpointClick(Sender: TObject);
begin
  if ObterPinpointOBMSelecionado = nil then Exit;
  if FMemPinDescricao.CanFocus then
    FMemPinDescricao.SetFocus;
end;

procedure TFormPrincipal.BtnOBMDupPinpointClick(Sender: TObject);
var
  Orig, Copia: TPinpoint;
  EtOrig, EtCopia: TEtapaTimelineOBM;
  I: Integer;
  SnapAnt: string;
begin
  Orig := ObterPinpointOBMSelecionado;
  if (FCasoAtual = nil) or (Orig = nil) then Exit;
  SalvarDetalhesPinpointSeNecessario;
  Orig := ObterPinpointOBMSelecionado;
  if Orig = nil then Exit;

  SnapAnt := FGrafo.CapturarSnapshotEstado;
  Copia := TPinpoint.Create;
  Copia.Descricao := Trim(Orig.Descricao) + ' (cópia)';
  Copia.PessoaFuncao := Orig.PessoaFuncao;
  Copia.MedidaPossivel := Orig.MedidaPossivel;
  Copia.ImportanciaSistema := Orig.ImportanciaSistema;
  Copia.Prioritario := Orig.Prioritario;
  Copia.JustificativaPrioridade := Orig.JustificativaPrioridade;
  Copia.DefinicaoOperacional := Orig.DefinicaoOperacional;
  Copia.UnidadeMedida := Orig.UnidadeMedida;
  Copia.FonteDados := Orig.FonteDados;
  Copia.FrequenciaColeta := Orig.FrequenciaColeta;
  Copia.LinhaBase := Orig.LinhaBase;
  Copia.IndicadoresContexto := Orig.IndicadoresContexto;
  Copia.CriterioMelhora := Orig.CriterioMelhora;
  Copia.ManutencaoMelhora := Orig.ManutencaoMelhora;
  Copia.IndicadorEfeitoColateral := Orig.IndicadorEfeitoColateral;
  Copia.ResultadosEsperados := Orig.ResultadosEsperados;

  for I := 0 to Orig.Timeline.Count - 1 do
  begin
    EtOrig := Orig.Timeline[I];
    EtCopia := TEtapaTimelineOBM.Create;
    EtCopia.Fase := EtOrig.Fase;
    EtCopia.Periodo := EtOrig.Periodo;
    EtCopia.OQueAcontece := EtOrig.OQueAcontece;
    EtCopia.DadosColetados := EtOrig.DadosColetados;
    EtCopia.Responsavel := EtOrig.Responsavel;
    Copia.Timeline.Add(EtCopia);
  end;

  FCasoAtual.Pinpoints.Add(Copia);
  FPinpointSelOBMId := Copia.Id;

  FGrafo.RegistrarUndoExterno(SnapAnt);
  MarcarModificado(True);
  AtualizarOBM;
  AtualizarEstadoBotoesGrafo;
  FStatusBar.SimpleText := 'Pinpoint duplicado.';
end;

procedure TFormPrincipal.BtnOBMDelPinpointClick(Sender: TObject);
var
  P: TPinpoint;
  SnapAnt: string;
begin
  P := ObterPinpointOBMSelecionado;
  if (FCasoAtual = nil) or (P = nil) then Exit;
  if ConfirmarNaTela(
    'Remover Pinpoint',
    'Deseja remover o pinpoint selecionado e sua timeline? Intervenções vinculadas passarão a ficar sem vínculo específico.',
    'Remover') then
  begin
    FDetalhesPinpointSujos := False;
    SnapAnt := FGrafo.CapturarSnapshotEstado;
    FCasoAtual.RemoverPinpointPorId(P.Id);
    FPinpointSelOBMId := '';
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarOBM;
    AtualizarEstadoBotoesGrafo;
    FStatusBar.SimpleText := 'Pinpoint removido.';
  end;
end;

procedure TFormPrincipal.GridOBMPinpointsSelection(Sender: TObject; aCol, aRow: Integer);
var
  Idx: Integer;
  NovoId: string;
begin
  if FAtualizandoUI or (FCasoAtual = nil) then Exit;
  Idx := aRow - 1;
  if (Idx < 0) or (Idx >= FCasoAtual.Pinpoints.Count) then Exit;
  NovoId := FCasoAtual.Pinpoints[Idx].Id;
  if NovoId = FPinpointSelOBMId then Exit;

  if SalvarDetalhesPinpointSeNecessario then
  begin
    FPinpointSelOBMId := NovoId;
    AtualizarOBM;
  end
  else
  begin
    FPinpointSelOBMId := NovoId;
    CarregarDetalhesPinpointSelecionado;
    AtualizarOBMComboTimeline;
    AtualizarOBMTimeline;
  end;
end;

procedure TFormPrincipal.GridOBMPinpointsDblClick(Sender: TObject);
begin
  BtnOBMEditPinpointClick(Sender);
end;

procedure TFormPrincipal.PinpointDetalheAlterado(Sender: TObject);
begin
  if FAtualizandoUI then Exit;
  if ObterPinpointOBMSelecionado = nil then Exit;
  if not FDetalhesPinpointSujos then
  begin
    FDetalhesPinpointSujos := True;
    AtualizarEstadoBotoesPinpointDet;
  end;
end;

procedure TFormPrincipal.BtnOBMSalvarPinDetClick(Sender: TObject);
begin
  if SalvarDetalhesPinpointSeNecessario then
  begin
    AtualizarOBM;
    FStatusBar.SimpleText := 'Detalhes do pinpoint salvos.';
  end;
end;

procedure TFormPrincipal.BtnOBMReverterPinDetClick(Sender: TObject);
begin
  CarregarDetalhesPinpointSelecionado;
  FStatusBar.SimpleText := 'Alterações não salvas do pinpoint revertidas.';
end;

{ --- Timeline A -> B -> A' --- }

procedure TFormPrincipal.CboOBMPinpointTimelineChange(Sender: TObject);
var
  Idx: Integer;
begin
  if FAtualizandoUI or (FCasoAtual = nil) then Exit;
  Idx := FCboOBMPinpointTimeline.ItemIndex;
  if (Idx >= 0) and (Idx < FCboOBMPinpointTimeline.Items.Count) and
     (FCboOBMPinpointTimeline.Items.Objects[Idx] is TPinpoint) then
  begin
    FPinpointSelOBMId := TPinpoint(FCboOBMPinpointTimeline.Items.Objects[Idx]).Id;
    AtualizarOBMPinpoints;
    AtualizarOBMTimeline;
  end;
end;

function TFormPrincipal.AbrirDialogoEtapaTimelineOBM(E: TEtapaTimelineOBM; Novo: Boolean): Boolean;
var
  Dlg: TForm;
  LblFase, LblPer, LblAcont, LblDados, LblResp: TLabel;
  CboFase: TComboBox;
  EdtPer, EdtResp: TEdit;
  MemAcont, MemDados: TMemo;
  BtnCancel, BtnOK: TButton;
begin
  Result := False;
  if E = nil then Exit;

  Dlg := TForm.CreateNew(Self);
  try
    if Novo then
      Dlg.Caption := 'Nova Etapa da Timeline A → B → A'''
    else
      Dlg.Caption := 'Editar Etapa da Timeline A → B → A''';
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 560;
    Dlg.ClientHeight := 430;

    LblFase := TLabel.Create(Dlg);
    LblFase.Parent := Dlg;
    LblFase.SetBounds(16, 14, 260, 20);
    LblFase.Caption := 'Fase (ex.: A, B, B - Acompanhamento, A''):';

    CboFase := TComboBox.Create(Dlg);
    CboFase.Parent := Dlg;
    CboFase.SetBounds(16, 36, 260, 28);
    CboFase.Style := csDropDown;
    CboFase.Items.Add('A - Observação inicial');
    CboFase.Items.Add('B - Intervenção');
    CboFase.Items.Add('B - Acompanhamento');
    CboFase.Items.Add('A'' - Reobservação');
    CboFase.Text := E.Fase;

    LblPer := TLabel.Create(Dlg);
    LblPer.Parent := Dlg;
    LblPer.SetBounds(290, 14, 254, 20);
    LblPer.Caption := 'Período (ex.: Semanas 1–2):';

    EdtPer := TEdit.Create(Dlg);
    EdtPer.Parent := Dlg;
    EdtPer.SetBounds(290, 36, 254, 28);
    EdtPer.Text := E.Periodo;

    LblAcont := TLabel.Create(Dlg);
    LblAcont.Parent := Dlg;
    LblAcont.SetBounds(16, 76, 528, 20);
    LblAcont.Caption := 'O que acontece nesta fase?';

    MemAcont := TMemo.Create(Dlg);
    MemAcont.Parent := Dlg;
    MemAcont.SetBounds(16, 98, 528, 92);
    MemAcont.WordWrap := True;
    MemAcont.ScrollBars := ssAutoVertical;
    MemAcont.Text := E.OQueAcontece;

    LblDados := TLabel.Create(Dlg);
    LblDados.Parent := Dlg;
    LblDados.SetBounds(16, 200, 528, 20);
    LblDados.Caption := 'Dados coletados:';

    MemDados := TMemo.Create(Dlg);
    MemDados.Parent := Dlg;
    MemDados.SetBounds(16, 222, 528, 80);
    MemDados.WordWrap := True;
    MemDados.ScrollBars := ssAutoVertical;
    MemDados.Text := E.DadosColetados;

    LblResp := TLabel.Create(Dlg);
    LblResp.Parent := Dlg;
    LblResp.SetBounds(16, 312, 528, 20);
    LblResp.Caption := 'Responsável pela etapa / coleta:';

    EdtResp := TEdit.Create(Dlg);
    EdtResp.Parent := Dlg;
    EdtResp.SetBounds(16, 334, 528, 28);
    EdtResp.Text := E.Responsavel;

    BtnCancel := CriarBotaoModal(Dlg, 'Cancelar', 348, 384, 94, 30, nil);
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Cancel := True;

    BtnOK := CriarBotaoModal(Dlg, 'Salvar', 450, 384, 94, 30, nil);
    BtnOK.ModalResult := mrOK;
    BtnOK.Default := True;

    AplicarTemaEmDialogo(Dlg);

    repeat
      if Dlg.ShowModal <> mrOK then Exit;
      if (Trim(CboFase.Text) = '') and (Trim(MemAcont.Text) = '') then
      begin
        AvisarNaTela('Campos obrigatórios', 'Informe ao menos a Fase ou O que acontece nesta etapa.');
        CboFase.SetFocus;
      end
      else
      begin
        E.Fase := Trim(CboFase.Text);
        E.Periodo := Trim(EdtPer.Text);
        E.OQueAcontece := Trim(MemAcont.Text);
        E.DadosColetados := Trim(MemDados.Text);
        E.Responsavel := Trim(EdtResp.Text);
        Result := True;
        Exit;
      end;
    until False;
  finally
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.BtnOBMAddEtapaClick(Sender: TObject);
var
  P: TPinpoint;
  Et: TEtapaTimelineOBM;
  SnapAnt: string;
begin
  if FCasoAtual = nil then Exit;
  SalvarDetalhesPinpointSeNecessario;
  P := ObterPinpointOBMSelecionado;
  if P = nil then
  begin
    AvisarNaTela('Nenhum Pinpoint selecionado', 'Cadastre e selecione um pinpoint antes de adicionar etapas na timeline.');
    Exit;
  end;

  Et := TEtapaTimelineOBM.Create;
  if AbrirDialogoEtapaTimelineOBM(Et, True) then
  begin
    SnapAnt := FGrafo.CapturarSnapshotEstado;
    P.Timeline.Add(Et);
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarOBMTimeline;
    AtualizarEstadoBotoesGrafo;
    if FGridOBMTimeline.RowCount > 1 then
      FGridOBMTimeline.Row := FGridOBMTimeline.RowCount - 1;
    FStatusBar.SimpleText := 'Etapa adicionada à timeline.';
  end
  else
    Et.Free;
end;

procedure TFormPrincipal.BtnOBMEditEtapaClick(Sender: TObject);
var
  Et: TEtapaTimelineOBM;
  SnapAnt: string;
begin
  Et := ObterEtapaTimelineSelecionada;
  if (FCasoAtual = nil) or (Et = nil) then Exit;
  SalvarDetalhesPinpointSeNecessario;
  SnapAnt := FGrafo.CapturarSnapshotEstado;
  if AbrirDialogoEtapaTimelineOBM(Et, False) then
  begin
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarOBMTimeline;
    AtualizarEstadoBotoesGrafo;
    FStatusBar.SimpleText := 'Etapa da timeline atualizada.';
  end;
end;

procedure TFormPrincipal.BtnOBMDelEtapaClick(Sender: TObject);
var
  P: TPinpoint;
  Idx: Integer;
  SnapAnt: string;
begin
  P := ObterPinpointOBMSelecionado;
  if (FCasoAtual = nil) or (P = nil) or (FGridOBMTimeline.Row < 1) then Exit;
  Idx := FGridOBMTimeline.Row - 1;
  if (Idx < 0) or (Idx >= P.Timeline.Count) then Exit;

  if ConfirmarNaTela('Excluir Etapa', 'Deseja excluir a etapa selecionada da timeline?', 'Excluir') then
  begin
    SalvarDetalhesPinpointSeNecessario;
    SnapAnt := FGrafo.CapturarSnapshotEstado;
    P.Timeline.Delete(Idx);
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarOBMTimeline;
    AtualizarEstadoBotoesGrafo;
    FStatusBar.SimpleText := 'Etapa excluída da timeline.';
  end;
end;

procedure TFormPrincipal.BtnOBMEtapaSubirClick(Sender: TObject);
var
  P: TPinpoint;
  Idx: Integer;
  SnapAnt: string;
begin
  P := ObterPinpointOBMSelecionado;
  if (FCasoAtual = nil) or (P = nil) or (FGridOBMTimeline.Row < 2) then Exit;
  Idx := FGridOBMTimeline.Row - 1;
  if (Idx <= 0) or (Idx >= P.Timeline.Count) then Exit;

  SalvarDetalhesPinpointSeNecessario;
  SnapAnt := FGrafo.CapturarSnapshotEstado;
  P.Timeline.Exchange(Idx, Idx - 1);
  FGrafo.RegistrarUndoExterno(SnapAnt);
  MarcarModificado(True);
  AtualizarOBMTimeline;
  FGridOBMTimeline.Row := Idx;
  AtualizarEstadoBotoesGrafo;
end;

procedure TFormPrincipal.BtnOBMEtapaDescerClick(Sender: TObject);
var
  P: TPinpoint;
  Idx: Integer;
  SnapAnt: string;
begin
  P := ObterPinpointOBMSelecionado;
  if (FCasoAtual = nil) or (P = nil) or (FGridOBMTimeline.Row < 1) then Exit;
  Idx := FGridOBMTimeline.Row - 1;
  if (Idx < 0) or (Idx >= P.Timeline.Count - 1) then Exit;

  SalvarDetalhesPinpointSeNecessario;
  SnapAnt := FGrafo.CapturarSnapshotEstado;
  P.Timeline.Exchange(Idx, Idx + 1);
  FGrafo.RegistrarUndoExterno(SnapAnt);
  MarcarModificado(True);
  AtualizarOBMTimeline;
  FGridOBMTimeline.Row := Idx + 2;
  AtualizarEstadoBotoesGrafo;
end;

procedure TFormPrincipal.BtnOBMModeloTimelineClick(Sender: TObject);
const
  FASES_MODELO: array[0..3] of string = (
    'A - Observação inicial',
    'B - Intervenção',
    'B - Acompanhamento',
    'A'' - Reobservação'
  );
var
  P: TPinpoint;
  I: Integer;
  Et: TEtapaTimelineOBM;
  SnapAnt: string;
begin
  if FCasoAtual = nil then Exit;
  SalvarDetalhesPinpointSeNecessario;
  P := ObterPinpointOBMSelecionado;
  if P = nil then
  begin
    AvisarNaTela('Nenhum Pinpoint selecionado', 'Cadastre e selecione um pinpoint antes de aplicar o modelo de timeline.');
    Exit;
  end;

  SnapAnt := FGrafo.CapturarSnapshotEstado;
  for I := Low(FASES_MODELO) to High(FASES_MODELO) do
  begin
    Et := TEtapaTimelineOBM.Create;
    Et.Fase := FASES_MODELO[I];
    P.Timeline.Add(Et);
  end;
  FGrafo.RegistrarUndoExterno(SnapAnt);
  MarcarModificado(True);
  AtualizarOBMTimeline;
  AtualizarEstadoBotoesGrafo;
  FStatusBar.SimpleText := 'Modelo padrão A → B → A'' adicionado à timeline.';
end;

procedure TFormPrincipal.GridOBMTimelineDblClick(Sender: TObject);
begin
  BtnOBMEditEtapaClick(Sender);
end;

{ --- Plano de Intervenção --- }

function TFormPrincipal.AbrirDialogoIntervencaoOBM(Interv: TIntervencaoOBM; Novo: Boolean): Boolean;
var
  Dlg: TForm;
  LblPin, LblComp, LblResp, LblMud, LblVer: TLabel;
  CboPin: TComboBox;
  EdtComp, EdtResp: TEdit;
  MemMud, MemVer: TMemo;
  BtnCancel, BtnOK: TButton;
  I, IdxSel: Integer;
  P: TPinpoint;
  Rot: string;
begin
  Result := False;
  if (Interv = nil) or (FCasoAtual = nil) then Exit;

  Dlg := TForm.CreateNew(Self);
  try
    if Novo then
      Dlg.Caption := 'Novo Componente do Plano de Intervenção'
    else
      Dlg.Caption := 'Editar Componente do Plano de Intervenção';
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 580;
    Dlg.ClientHeight := 470;

    LblPin := TLabel.Create(Dlg);
    LblPin.Parent := Dlg;
    LblPin.SetBounds(16, 14, 548, 20);
    LblPin.Caption := 'Pinpoint vinculado (opcional):';

    CboPin := TComboBox.Create(Dlg);
    CboPin.Parent := Dlg;
    CboPin.SetBounds(16, 36, 548, 28);
    CboPin.Style := csDropDownList;
    CboPin.Items.AddObject('(Geral / sem vínculo específico)', nil);
    IdxSel := 0;
    for I := 0 to FCasoAtual.Pinpoints.Count - 1 do
    begin
      P := FCasoAtual.Pinpoints[I];
      Rot := StringReplace(Trim(P.Descricao), LineEnding, ' ', [rfReplaceAll]);
      if Rot = '' then
        Rot := Format('(Pinpoint %d sem descrição)', [I + 1]);
      if Length(Rot) > 64 then
        Rot := CortarUTF8Seguro(Rot, 64) + '…';
      if P.Prioritario then
        Rot := '★ ' + Rot;
      CboPin.Items.AddObject(Rot, P);
      if (Interv.PinpointId <> '') and (P.Id = Interv.PinpointId) then
        IdxSel := I + 1;
    end;
    CboPin.ItemIndex := IdxSel;

    LblComp := TLabel.Create(Dlg);
    LblComp.Parent := Dlg;
    LblComp.SetBounds(16, 74, 548, 20);
    LblComp.Caption := 'Componente da intervenção (procedimento específico):';

    EdtComp := TEdit.Create(Dlg);
    EdtComp.Parent := Dlg;
    EdtComp.SetBounds(16, 96, 548, 28);
    EdtComp.Text := Interv.Componente;

    LblResp := TLabel.Create(Dlg);
    LblResp.Parent := Dlg;
    LblResp.SetBounds(16, 134, 548, 20);
    LblResp.Caption := 'Quem fará? (Responsável):';

    EdtResp := TEdit.Create(Dlg);
    EdtResp.Parent := Dlg;
    EdtResp.SetBounds(16, 156, 548, 28);
    EdtResp.Text := Interv.Responsavel;

    LblMud := TLabel.Create(Dlg);
    LblMud.Parent := Dlg;
    LblMud.SetBounds(16, 194, 548, 20);
    LblMud.Caption := 'O que muda na contingência? (antecedentes, esforço, feedback, consequências):';

    MemMud := TMemo.Create(Dlg);
    MemMud.Parent := Dlg;
    MemMud.SetBounds(16, 216, 548, 88);
    MemMud.WordWrap := True;
    MemMud.ScrollBars := ssAutoVertical;
    MemMud.Text := Interv.MudancaContingencia;

    LblVer := TLabel.Create(Dlg);
    LblVer.Parent := Dlg;
    LblVer.SetBounds(16, 314, 548, 20);
    LblVer.Caption := 'Como verificar se foi aplicado? (verificação de integridade):';

    MemVer := TMemo.Create(Dlg);
    MemVer.Parent := Dlg;
    MemVer.SetBounds(16, 336, 548, 76);
    MemVer.WordWrap := True;
    MemVer.ScrollBars := ssAutoVertical;
    MemVer.Text := Interv.VerificacaoIntegridade;

    BtnCancel := CriarBotaoModal(Dlg, 'Cancelar', 368, 424, 94, 30, nil);
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Cancel := True;

    BtnOK := CriarBotaoModal(Dlg, 'Salvar', 470, 424, 94, 30, nil);
    BtnOK.ModalResult := mrOK;
    BtnOK.Default := True;

    AplicarTemaEmDialogo(Dlg);

    repeat
      if Dlg.ShowModal <> mrOK then Exit;
      if Trim(EdtComp.Text) = '' then
      begin
        AvisarNaTela('Campo obrigatório', 'Informe o componente da intervenção antes de salvar.');
        EdtComp.SetFocus;
      end
      else
      begin
        if (CboPin.ItemIndex > 0) and (CboPin.Items.Objects[CboPin.ItemIndex] is TPinpoint) then
          Interv.PinpointId := TPinpoint(CboPin.Items.Objects[CboPin.ItemIndex]).Id
        else
          Interv.PinpointId := '';
        Interv.Componente := Trim(EdtComp.Text);
        Interv.Responsavel := Trim(EdtResp.Text);
        Interv.MudancaContingencia := Trim(MemMud.Text);
        Interv.VerificacaoIntegridade := Trim(MemVer.Text);
        Result := True;
        Exit;
      end;
    until False;
  finally
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.BtnOBMAddIntervClick(Sender: TObject);
var
  Interv: TIntervencaoOBM;
  SnapAnt: string;
begin
  if FCasoAtual = nil then Exit;
  SalvarDetalhesPinpointSeNecessario;
  Interv := TIntervencaoOBM.Create;
  if FPinpointSelOBMId <> '' then
    Interv.PinpointId := FPinpointSelOBMId;

  if AbrirDialogoIntervencaoOBM(Interv, True) then
  begin
    SnapAnt := FGrafo.CapturarSnapshotEstado;
    FCasoAtual.IntervencoesOBM.Add(Interv);
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarOBMIntervencoes;
    AtualizarOBMResumoBarra;
    AtualizarEstadoBotoesGrafo;
    if FGridOBMIntervencoes.RowCount > 1 then
      FGridOBMIntervencoes.Row := FGridOBMIntervencoes.RowCount - 1;
    FStatusBar.SimpleText := 'Componente de intervenção adicionado.';
  end
  else
    Interv.Free;
end;

procedure TFormPrincipal.BtnOBMEditIntervClick(Sender: TObject);
var
  Interv: TIntervencaoOBM;
  SnapAnt: string;
begin
  Interv := ObterIntervencaoOBMSelecionada;
  if (FCasoAtual = nil) or (Interv = nil) then Exit;
  SalvarDetalhesPinpointSeNecessario;
  SnapAnt := FGrafo.CapturarSnapshotEstado;
  if AbrirDialogoIntervencaoOBM(Interv, False) then
  begin
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarOBMIntervencoes;
    AtualizarEstadoBotoesGrafo;
    FStatusBar.SimpleText := 'Componente de intervenção atualizado.';
  end;
end;

procedure TFormPrincipal.BtnOBMDelIntervClick(Sender: TObject);
var
  Interv: TIntervencaoOBM;
  SnapAnt: string;
begin
  Interv := ObterIntervencaoOBMSelecionada;
  if (FCasoAtual = nil) or (Interv = nil) then Exit;
  if ConfirmarNaTela('Excluir Componente', 'Deseja excluir o componente selecionado do Plano de Intervenção?', 'Excluir') then
  begin
    SalvarDetalhesPinpointSeNecessario;
    SnapAnt := FGrafo.CapturarSnapshotEstado;
    FCasoAtual.RemoverIntervencaoOBMPorId(Interv.Id);
    FGrafo.RegistrarUndoExterno(SnapAnt);
    MarcarModificado(True);
    AtualizarOBMIntervencoes;
    AtualizarOBMResumoBarra;
    AtualizarEstadoBotoesGrafo;
    FStatusBar.SimpleText := 'Componente de intervenção excluído.';
  end;
end;

procedure TFormPrincipal.GridOBMIntervencoesDblClick(Sender: TObject);
begin
  BtnOBMEditIntervClick(Sender);
end;

{ --- Sub-aba 5: Organograma Funcional --- }

procedure TFormPrincipal.AtualizarEstadoBotoesOrganograma;
var
  TemSel: Boolean;
begin
  if FOrganogramaCanvas = nil then Exit;
  TemSel := (FOrganogramaCanvas.NoSelecionado <> nil) or (FOrganogramaCanvas.ArestaSelecionada <> nil);
  if FBtnOBMOrgEditar <> nil then FBtnOBMOrgEditar.Enabled := TemSel;
  if FBtnOBMOrgRemover <> nil then FBtnOBMOrgRemover.Enabled := TemSel;
  if FBtnOBMOrgConectar <> nil then FBtnOBMOrgConectar.Ativo := FOrganogramaCanvas.ModoConectar;
  if FBtnOBMOrgGrade <> nil then FBtnOBMOrgGrade.Ativo := FOrganogramaCanvas.MostrarGrade;
  if FBtnOBMOrgOrganizar <> nil then
    FBtnOBMOrgOrganizar.Enabled := (FCasoAtual <> nil) and (FCasoAtual.Organograma.Nos.Count > 0);
end;

procedure TFormPrincipal.AtualizarOBMOrganograma;
begin
  if FOrganogramaCanvas = nil then Exit;
  if FOrganogramaCanvas.Caso <> FCasoAtual then
    FOrganogramaCanvas.Caso := FCasoAtual
  else
  begin
    // Limpa seleção órfã após Undo/Redo
    if (FOrganogramaCanvas.NoSelecionadoId <> '') and (FOrganogramaCanvas.NoSelecionado = nil) then
      FOrganogramaCanvas.SelecionarNoPorId('');
    if (FOrganogramaCanvas.ArestaSelecionadaId <> '') and (FOrganogramaCanvas.ArestaSelecionada = nil) then
      FOrganogramaCanvas.SelecionarArestaPorId('');
    FOrganogramaCanvas.InvalidarRotas;
    FOrganogramaCanvas.Invalidate;
  end;
  AtualizarEstadoBotoesOrganograma;
  if FPaintOBMOrgLegenda <> nil then
    FPaintOBMOrgLegenda.Invalidate;
end;

function TFormPrincipal.OrganogramaCapturarSnapshot: string;
begin
  if FGrafo <> nil then
    Result := FGrafo.CapturarSnapshotEstado
  else
    Result := '';
end;

procedure TFormPrincipal.OrganogramaRegistrarUndo(const SnapAnterior: string);
begin
  if (FGrafo <> nil) and (SnapAnterior <> '') then
    FGrafo.RegistrarUndoExterno(SnapAnterior);
end;

procedure TFormPrincipal.OrganogramaAlterado(Sender: TObject);
begin
  MarcarModificado(True);
  AtualizarOBMResumoBarra;
  AtualizarEstadoBotoesGrafo;
  AtualizarEstadoBotoesOrganograma;
end;

procedure TFormPrincipal.OrganogramaSelecaoAlterada(Sender: TObject);
begin
  AtualizarEstadoBotoesOrganograma;
end;

procedure TFormPrincipal.OrganogramaModoConectarAlterado(Sender: TObject);
begin
  AtualizarEstadoBotoesOrganograma;
  if (FOrganogramaCanvas <> nil) and FOrganogramaCanvas.ModoConectar then
    FStatusBar.SimpleText := 'Organograma: clique no nó de origem e depois no nó de destino (Esc cancela).'
  else
    FStatusBar.SimpleText := 'Pronto.';
end;

function TFormPrincipal.AbrirDialogoNoOrganograma(No: TNoOrganograma; Novo: Boolean): Boolean;
var
  Dlg: TForm;
  Lbl: TLabel;
  EdtTit: TEdit;
  CboTipo, CboSelo: TComboBox;
  MemDesc: TMemo;
  BtnOK, BtnCancel: TButton;
begin
  Result := False;
  if No = nil then Exit;

  Dlg := TForm.CreateNew(Self);
  try
    if Novo then Dlg.Caption := 'Novo Nó no Organograma Funcional'
    else Dlg.Caption := 'Editar Nó do Organograma Funcional';
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 500;
    Dlg.ClientHeight := 346;

    Lbl := TLabel.Create(Dlg);
    Lbl.Parent := Dlg;
    Lbl.Left := 16; Lbl.Top := 14;
    Lbl.Caption := 'Título (nome do setor, função ou ator externo):';

    EdtTit := TEdit.Create(Dlg);
    EdtTit.Parent := Dlg;
    EdtTit.Left := 16; EdtTit.Top := 34; EdtTit.Width := 468;
    EdtTit.Text := No.Titulo;

    Lbl := TLabel.Create(Dlg);
    Lbl.Parent := Dlg;
    Lbl.Left := 16; Lbl.Top := 72;
    Lbl.Caption := 'Tipo de nó:';

    CboTipo := TComboBox.Create(Dlg);
    CboTipo.Parent := Dlg;
    CboTipo.Left := 16; CboTipo.Top := 92; CboTipo.Width := 224;
    CboTipo.Style := csDropDownList;
    CboTipo.Items.Add(NomeTipoNoOrganogramaAmigavel(tnoSetor));
    CboTipo.Items.Add(NomeTipoNoOrganogramaAmigavel(tnoFuncao));
    CboTipo.Items.Add(NomeTipoNoOrganogramaAmigavel(tnoAtorExterno));
    CboTipo.ItemIndex := Ord(No.TipoNo);

    Lbl := TLabel.Create(Dlg);
    Lbl.Parent := Dlg;
    Lbl.Left := 256; Lbl.Top := 72;
    Lbl.Caption := 'Selo de alerta (opcional):';

    CboSelo := TComboBox.Create(Dlg);
    CboSelo.Parent := Dlg;
    CboSelo.Left := 256; CboSelo.Top := 92; CboSelo.Width := 228;
    CboSelo.Style := csDropDownList;
    CboSelo.Items.Add(NomeSeloOrganogramaAmigavel(soNenhum));
    CboSelo.Items.Add(NomeSeloOrganogramaAmigavel(soGargalo));
    CboSelo.Items.Add(NomeSeloOrganogramaAmigavel(soDuplicacao));
    CboSelo.Items.Add(NomeSeloOrganogramaAmigavel(soConflito));
    CboSelo.ItemIndex := Ord(No.Selo);

    Lbl := TLabel.Create(Dlg);
    Lbl.Parent := Dlg;
    Lbl.Left := 16; Lbl.Top := 132;
    Lbl.Caption := 'Descrição / responsabilidades / produtos entregues (opcional):';

    MemDesc := TMemo.Create(Dlg);
    MemDesc.Parent := Dlg;
    MemDesc.Left := 16; MemDesc.Top := 152; MemDesc.Width := 468; MemDesc.Height := 126;
    MemDesc.WordWrap := True;
    MemDesc.ScrollBars := ssAutoVertical;
    MemDesc.Text := No.Descricao;

    BtnCancel := CriarBotaoModal(Dlg, 'Cancelar', 292, 298, 92, 30, nil);
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Cancel := True;

    BtnOK := CriarBotaoModal(Dlg, 'Salvar', 392, 298, 92, 30, nil);
    BtnOK.ModalResult := mrOK;
    BtnOK.Default := True;

    AplicarTemaEmDialogo(Dlg);

    repeat
      if Dlg.ShowModal <> mrOK then Exit;
      if Trim(EdtTit.Text) = '' then
      begin
        AvisarNaTela('Campo obrigatório', 'Informe um título para o nó antes de salvar.');
        EdtTit.SetFocus;
      end
      else
      begin
        No.Titulo := Trim(EdtTit.Text);
        No.TipoNo := TTipoNoOrganograma(EnsureRange(CboTipo.ItemIndex, 0, Ord(High(TTipoNoOrganograma))));
        No.Selo := TSeloOrganograma(EnsureRange(CboSelo.ItemIndex, 0, Ord(High(TSeloOrganograma))));
        No.Descricao := Trim(MemDesc.Text);
        Result := True;
        Exit;
      end;
    until False;
  finally
    Dlg.Free;
  end;
end;

function TFormPrincipal.AbrirDialogoArestaOrganograma(Aresta: TArestaOrganograma; Novo: Boolean): Boolean;
var
  Dlg: TForm;
  Lbl, LblPar: TLabel;
  CboTipo: TComboBox;
  EdtRotulo: TEdit;
  BtnOK, BtnCancel: TButton;
  NoOrig, NoDest: TNoOrganograma;
  TitOrig, TitDest: string;
begin
  Result := False;
  if (Aresta = nil) or (FCasoAtual = nil) then Exit;

  NoOrig := FCasoAtual.Organograma.BuscarNoPorId(Aresta.OrigemId);
  NoDest := FCasoAtual.Organograma.BuscarNoPorId(Aresta.DestinoId);
  if NoOrig <> nil then TitOrig := NoOrig.Titulo else TitOrig := '(Origem)';
  if NoDest <> nil then TitDest := NoDest.Titulo else TitDest := '(Destino)';

  Dlg := TForm.CreateNew(Self);
  try
    if Novo then Dlg.Caption := 'Nova Seta / Fluxo no Organograma'
    else Dlg.Caption := 'Editar Seta / Fluxo no Organograma';
    Dlg.Position := poMainFormCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 460;
    Dlg.ClientHeight := 232;

    LblPar := TLabel.Create(Dlg);
    LblPar.Parent := Dlg;
    LblPar.Left := 16; LblPar.Top := 14;
    LblPar.Font.Style := [fsBold];
    LblPar.Caption := TitOrig + '  →  ' + TitDest;

    Lbl := TLabel.Create(Dlg);
    Lbl.Parent := Dlg;
    Lbl.Left := 16; Lbl.Top := 46;
    Lbl.Caption := 'Tipo de seta:';

    CboTipo := TComboBox.Create(Dlg);
    CboTipo.Parent := Dlg;
    CboTipo.Left := 16; CboTipo.Top := 66; CboTipo.Width := 428;
    CboTipo.Style := csDropDownList;
    CboTipo.Items.Add(NomeTipoSetaOrganogramaAmigavel(tsoTrabalho) + '  (linha sólida)');
    CboTipo.Items.Add(NomeTipoSetaOrganogramaAmigavel(tsoInformacao) + '  (linha tracejada)');
    CboTipo.Items.Add(NomeTipoSetaOrganogramaAmigavel(tsoSupervisao) + '  (linha pontilhada)');
    CboTipo.ItemIndex := Ord(Aresta.TipoSeta);

    Lbl := TLabel.Create(Dlg);
    Lbl.Parent := Dlg;
    Lbl.Left := 16; Lbl.Top := 106;
    Lbl.Caption := 'Rótulo opcional (ex.: encaminhamento, relatório, aprovação):';

    EdtRotulo := TEdit.Create(Dlg);
    EdtRotulo.Parent := Dlg;
    EdtRotulo.Left := 16; EdtRotulo.Top := 126; EdtRotulo.Width := 428;
    EdtRotulo.Text := Aresta.Rotulo;

    BtnCancel := CriarBotaoModal(Dlg, 'Cancelar', 252, 182, 92, 30, nil);
    BtnCancel.ModalResult := mrCancel;
    BtnCancel.Cancel := True;

    BtnOK := CriarBotaoModal(Dlg, 'Salvar', 352, 182, 92, 30, nil);
    BtnOK.ModalResult := mrOK;
    BtnOK.Default := True;

    AplicarTemaEmDialogo(Dlg);

    if Dlg.ShowModal = mrOK then
    begin
      Aresta.TipoSeta := TTipoSetaOrganograma(EnsureRange(CboTipo.ItemIndex, 0, Ord(High(TTipoSetaOrganograma))));
      Aresta.Rotulo := Trim(EdtRotulo.Text);
      Result := True;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.OrganogramaCriarNoEm(Sender: TObject; WorldX, WorldY: Double);
var
  No: TNoOrganograma;
  SnapAnt: string;
begin
  if FCasoAtual = nil then Exit;
  SalvarDetalhesPinpointSeNecessario;
  No := TNoOrganograma.Create;
  No.X := WorldX;
  No.Y := WorldY;
  if AbrirDialogoNoOrganograma(No, True) then
  begin
    SnapAnt := FGrafo.CapturarSnapshotEstado;
    FCasoAtual.Organograma.Nos.Add(No);
    FGrafo.RegistrarUndoExterno(SnapAnt);
    FOrganogramaCanvas.SelecionarNoPorId(No.Id);
    FOrganogramaCanvas.InvalidarRotas;
    FOrganogramaCanvas.Invalidate;
    OrganogramaAlterado(Self);
    FStatusBar.SimpleText := 'Nó adicionado ao Organograma Funcional.';
  end
  else
    No.Free;
end;

procedure TFormPrincipal.OrganogramaEditarNo(Sender: TObject; No: TNoOrganograma);
var
  SnapAnt: string;
begin
  if (FCasoAtual = nil) or (No = nil) then Exit;
  SalvarDetalhesPinpointSeNecessario;
  SnapAnt := FGrafo.CapturarSnapshotEstado;
  if AbrirDialogoNoOrganograma(No, False) then
  begin
    FGrafo.RegistrarUndoExterno(SnapAnt);
    FOrganogramaCanvas.InvalidarRotas;
    FOrganogramaCanvas.Invalidate;
    OrganogramaAlterado(Self);
    FStatusBar.SimpleText := 'Nó do organograma atualizado.';
  end;
end;

procedure TFormPrincipal.OrganogramaEditarAresta(Sender: TObject; Aresta: TArestaOrganograma);
var
  SnapAnt: string;
begin
  if (FCasoAtual = nil) or (Aresta = nil) then Exit;
  SalvarDetalhesPinpointSeNecessario;
  SnapAnt := FGrafo.CapturarSnapshotEstado;
  if AbrirDialogoArestaOrganograma(Aresta, False) then
  begin
    FGrafo.RegistrarUndoExterno(SnapAnt);
    FOrganogramaCanvas.InvalidarRotas;
    FOrganogramaCanvas.Invalidate;
    OrganogramaAlterado(Self);
    FStatusBar.SimpleText := 'Fluxo do organograma atualizado.';
  end;
end;

procedure TFormPrincipal.OrganogramaConectarNos(Sender: TObject; Origem, Destino: TNoOrganograma);
var
  Aresta: TArestaOrganograma;
  SnapAnt: string;
begin
  if (FCasoAtual = nil) or (Origem = nil) or (Destino = nil) or (Origem.Id = Destino.Id) then Exit;
  SalvarDetalhesPinpointSeNecessario;
  Aresta := TArestaOrganograma.Create;
  Aresta.OrigemId := Origem.Id;
  Aresta.DestinoId := Destino.Id;
  Aresta.TipoSeta := tsoTrabalho;
  if AbrirDialogoArestaOrganograma(Aresta, True) then
  begin
    SnapAnt := FGrafo.CapturarSnapshotEstado;
    FCasoAtual.Organograma.Arestas.Add(Aresta);
    FGrafo.RegistrarUndoExterno(SnapAnt);
    FOrganogramaCanvas.SelecionarArestaPorId(Aresta.Id);
    FOrganogramaCanvas.InvalidarRotas;
    FOrganogramaCanvas.Invalidate;
    OrganogramaAlterado(Self);
    FStatusBar.SimpleText := 'Fluxo adicionado ao Organograma Funcional.';
  end
  else
    Aresta.Free;
end;

procedure TFormPrincipal.BtnOBMOrgAddNoClick(Sender: TObject);
var
  WX, WY: Double;
  Off: Integer;
begin
  if (FCasoAtual = nil) or (FOrganogramaCanvas = nil) then Exit;
  FOrganogramaCanvas.ObterCentroVisivelWorld(WX, WY);
  Off := (FCasoAtual.Organograma.Nos.Count mod 5) * 26;
  OrganogramaCriarNoEm(Self, WX + Off, WY + Off);
end;

procedure TFormPrincipal.BtnOBMOrgConectarClick(Sender: TObject);
begin
  if FOrganogramaCanvas = nil then Exit;
  if FOrganogramaCanvas.ModoConectar then
    FOrganogramaCanvas.CancelarModoConectar
  else
    FOrganogramaCanvas.IniciarModoConectar(FOrganogramaCanvas.NoSelecionado);
end;

procedure TFormPrincipal.BtnOBMOrgEditarClick(Sender: TObject);
begin
  if FOrganogramaCanvas = nil then Exit;
  if FOrganogramaCanvas.NoSelecionado <> nil then
    OrganogramaEditarNo(Self, FOrganogramaCanvas.NoSelecionado)
  else if FOrganogramaCanvas.ArestaSelecionada <> nil then
    OrganogramaEditarAresta(Self, FOrganogramaCanvas.ArestaSelecionada);
end;

procedure TFormPrincipal.BtnOBMOrgRemoverClick(Sender: TObject);
begin
  if FOrganogramaCanvas = nil then Exit;
  if FOrganogramaCanvas.NoSelecionado <> nil then
  begin
    if ConfirmarNaTela('Remover Nó', 'Deseja remover o nó selecionado e suas setas conectadas?', 'Remover') then
      FOrganogramaCanvas.RemoverSelecao;
  end
  else if FOrganogramaCanvas.ArestaSelecionada <> nil then
  begin
    if ConfirmarNaTela('Remover Seta', 'Deseja remover o fluxo selecionado?', 'Remover') then
      FOrganogramaCanvas.RemoverSelecao;
  end;
end;

procedure TFormPrincipal.BtnOBMOrgOrganizarClick(Sender: TObject);
begin
  if FOrganogramaCanvas = nil then Exit;
  SalvarDetalhesPinpointSeNecessario;
  FOrganogramaCanvas.OrganizarEmCamadas;
  FStatusBar.SimpleText := 'Organograma organizado em camadas.';
end;

procedure TFormPrincipal.BtnOBMOrgZoomOutClick(Sender: TObject);
begin
  if FOrganogramaCanvas <> nil then
    FOrganogramaCanvas.ZoomOut;
end;

procedure TFormPrincipal.BtnOBMOrgZoomInClick(Sender: TObject);
begin
  if FOrganogramaCanvas <> nil then
    FOrganogramaCanvas.ZoomIn;
end;

procedure TFormPrincipal.BtnOBMOrgAjustarClick(Sender: TObject);
begin
  if FOrganogramaCanvas <> nil then
    FOrganogramaCanvas.AjustarTela;
end;

procedure TFormPrincipal.BtnOBMOrgGradeClick(Sender: TObject);
begin
  if FOrganogramaCanvas = nil then Exit;
  FOrganogramaCanvas.MostrarGrade := not FOrganogramaCanvas.MostrarGrade;
  AtualizarEstadoBotoesOrganograma;
end;

procedure TFormPrincipal.PaintOBMOrgLegendaPaint(Sender: TObject);
var
  C: TCanvas;
  Escuro: Boolean;
  CorBg, CorBorda, CorTxt, CorSec, CorItem: TColor;
  X, YMid, H, WItem: Integer;

  procedure DesenharDivisor;
  begin
    C.Pen.Color := CorBorda;
    C.Pen.Style := psSolid;
    C.Pen.Width := 1;
    C.Line(X, 7, X, H - 7);
    Inc(X, 10);
  end;

  procedure DesenharLegSeta(Tipo: TTipoSetaOrganograma; const Tit: string);
  var
    LX: Integer;
  begin
    CorItem := CorTipoSetaOrganograma(Tipo, Escuro);
    C.Pen.Color := CorItem;
    C.Pen.Width := 2;
    C.Pen.Style := psSolid;
    case Tipo of
      tsoTrabalho:
        C.Line(X, YMid, X + 20, YMid);
      tsoInformacao:
        begin
          C.Line(X, YMid, X + 7, YMid);
          C.Line(X + 11, YMid, X + 18, YMid);
        end;
      tsoSupervisao:
        begin
          LX := X;
          while LX <= X + 18 do
          begin
            C.Line(LX, YMid, LX + 2, YMid);
            Inc(LX, 5);
          end;
        end;
    end;
    // Ponta da seta
    C.Brush.Style := bsSolid;
    C.Brush.Color := CorItem;
    C.Pen.Width := 1;
    C.Polygon([Point(X + 22, YMid), Point(X + 16, YMid - 3), Point(X + 16, YMid + 3)]);
    Inc(X, 26);

    C.Brush.Style := bsClear;
    C.Font.Color := CorTxt;
    C.Font.Style := [];
    C.TextOut(X, YMid - C.TextHeight('Ag') div 2, Tit);
    Inc(X, LarguraTextoAC(C, Tit) + 12);
  end;

  procedure DesenharLegSelo(Selo: TSeloOrganograma);
  var
    Txt: string;
    SW, SH: Integer;
  begin
    Txt := RotuloSeloOrganogramaCurto(Selo);
    CorItem := CorSeloOrganograma(Selo, Escuro);
    C.Font.Style := [fsBold];
    SW := LarguraTextoAC(C, Txt) + 10;
    SH := C.TextHeight('Ag') + 4;
    C.Brush.Style := bsSolid;
    C.Brush.Color := CorItem;
    C.Pen.Style := psClear;
    C.RoundRect(X, YMid - SH div 2, X + SW, YMid + SH div 2, SH, SH);
    C.Brush.Style := bsClear;
    C.Font.Color := clWhite;
    C.TextOut(X + 5, YMid - C.TextHeight('Ag') div 2, Txt);
    Inc(X, SW + 8);
  end;

begin
  C := FPaintOBMOrgLegenda.Canvas;
  Escuro := (FDoc <> nil) and FDoc.Configuracoes.TemaEscuro;
  H := FPaintOBMOrgLegenda.Height;
  YMid := H div 2;

  if Escuro then
  begin
    CorBg := $0028211C;
    CorBorda := $00473C34;
    CorTxt := $00EFE8E1;
    CorSec := $00B5A99D;
  end
  else
  begin
    CorBg := $00F4EFEA;
    CorBorda := $00DDD4CA;
    CorTxt := $002C221A;
    CorSec := $006E6258;
  end;

  C.Brush.Style := bsSolid;
  C.Brush.Color := CorBg;
  C.FillRect(Rect(0, 0, FPaintOBMOrgLegenda.Width, H));
  C.Pen.Color := CorBorda;
  C.Pen.Width := 1;
  C.Line(0, 0, FPaintOBMOrgLegenda.Width, 0);

  C.Font.Name := NomeFonteSistema;
  C.Font.Size := Max(8, EnsureRange(FDoc.Configuracoes.TamanhoFonte - 2, 8, 11));
  X := 10;

  // Grupo 1: Nós
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := CorSec;
  C.TextOut(X, YMid - C.TextHeight('Ag') div 2, 'Nós:');
  Inc(X, LarguraTextoAC(C, 'Nós:') + 8);

  // Mini ícone Setor
  CorItem := CorTipoNoOrganograma(tnoSetor, Escuro);
  C.Brush.Style := bsSolid;
  C.Brush.Color := CorBg;
  C.Pen.Color := CorItem;
  C.Pen.Width := 1;
  C.RoundRect(X, YMid - 7, X + 16, YMid + 7, 3, 3);
  C.Brush.Color := CorItem;
  C.FillRect(Rect(X + 1, YMid - 6, X + 15, YMid - 1));
  Inc(X, 20);
  C.Brush.Style := bsClear; C.Font.Style := []; C.Font.Color := CorTxt;
  C.TextOut(X, YMid - C.TextHeight('Ag') div 2, 'Setor');
  Inc(X, LarguraTextoAC(C, 'Setor') + 10);

  // Mini ícone Função
  CorItem := CorTipoNoOrganograma(tnoFuncao, Escuro);
  C.Brush.Style := bsSolid;
  C.Brush.Color := CorBg;
  C.Pen.Color := CorItem;
  C.RoundRect(X, YMid - 7, X + 16, YMid + 7, 7, 7);
  C.Brush.Color := CorItem;
  C.FillRect(Rect(X + 2, YMid - 5, X + 5, YMid + 5));
  Inc(X, 20);
  C.Brush.Style := bsClear; C.Font.Style := []; C.Font.Color := CorTxt;
  C.TextOut(X, YMid - C.TextHeight('Ag') div 2, 'Função');
  Inc(X, LarguraTextoAC(C, 'Função') + 10);

  // Mini ícone Ator externo
  CorItem := CorTipoNoOrganograma(tnoAtorExterno, Escuro);
  C.Pen.Color := CorItem;
  C.Pen.Style := psDot;
  C.Brush.Style := bsClear;
  C.Rectangle(X, YMid - 7, X + 16, YMid + 7);
  C.Pen.Style := psSolid;
  Inc(X, 20);
  C.Font.Style := []; C.Font.Color := CorTxt;
  C.TextOut(X, YMid - C.TextHeight('Ag') div 2, 'Ator externo');
  Inc(X, LarguraTextoAC(C, 'Ator externo') + 10);

  DesenharDivisor;

  // Grupo 2: Setas
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := CorSec;
  C.TextOut(X, YMid - C.TextHeight('Ag') div 2, 'Setas:');
  Inc(X, LarguraTextoAC(C, 'Setas:') + 8);

  DesenharLegSeta(tsoTrabalho, 'Trabalho');
  DesenharLegSeta(tsoInformacao, 'Informação');
  DesenharLegSeta(tsoSupervisao, 'Supervisão');

  DesenharDivisor;

  // Grupo 3: Selos
  C.Brush.Style := bsClear;
  C.Font.Style := [fsBold];
  C.Font.Color := CorSec;
  C.TextOut(X, YMid - C.TextHeight('Ag') div 2, 'Selos:');
  Inc(X, LarguraTextoAC(C, 'Selos:') + 8);

  DesenharLegSelo(soGargalo);
  DesenharLegSelo(soDuplicacao);
  DesenharLegSelo(soConflito);
  WItem := X;
  if WItem < 0 then Exit;
end;

{ --- Quadro Branco independente estilo Miro/Excalidraw (Etapa C) --- }

const
  QB_CORES_BORDA: array[0..7] of string = (
    '', '#1E1E1E', '#2563EB', '#16A34A', '#DC2626', '#EA580C', '#9333EA', '#FFFFFF'
  );
  QB_NOMES_BORDA: array[0..7] of string = (
    'Borda padrão do tema', 'Grafite', 'Azul', 'Verde', 'Vermelho', 'Laranja', 'Roxo', 'Branco'
  );
  QB_CORES_FUNDO: array[0..7] of string = (
    '', '#FFF59D', '#C8E6C9', '#BBDEFB', '#F8BBD0', '#FFCCBC', '#E1BEE7', '#FFFFFF'
  );
  QB_NOMES_FUNDO: array[0..7] of string = (
    'Sem fundo (ou amarelo padrão em Post-it)', 'Amarelo Post-it', 'Verde menta',
    'Azul céu', 'Rosa suave', 'Pêssego', 'Lilás', 'Branco'
  );
  QB_ESPESSURAS: array[0..3] of Integer = (1, 2, 3, 5);
  QB_FERRAMENTAS_ORDEM: array[0..7] of TFerramentaQuadroLivre = (
    fqlSelecionar, fqlPostIt, fqlRetangulo, fqlElipse,
    fqlTexto, fqlSeta, fqlTracoLivre, fqlBorracha
  );
  QB_FERRAMENTAS_HINTS: array[0..7] of string = (
    'Selecionar / Mover (V ou 1)',
    'Post-it / Nota adesiva (N ou 2)',
    'Retângulo (R ou 3)',
    'Elipse (O ou 4)',
    'Texto (T ou 5)',
    'Seta / Conector inteligente (A ou 6)',
    'Traço livre (P ou 7)',
    'Borracha / Remover (E ou 8)'
  );
  QB_MAX_UNDO = 60;

procedure TFormPrincipal.ConstruirAbaQuadroBranco;
var
  I, XCur: Integer;
  BtnF: TBotaoFerramentaQB;
  Sw: TBotaoCorSwatchQB;
  BtnE: TBotaoPlano;
  MI: TMenuItem;
begin
  if FCasoQuadroBrancoIndep = nil then
  begin
    FCasoQuadroBrancoIndep := TCaso.Create;
    FCasoQuadroBrancoIndep.Codigo := 'Quadro Branco';
  end;
  if FUndoQuadroBranco = nil then
    FUndoQuadroBranco := TStringList.Create;
  if FRedoQuadroBranco = nil then
    FRedoQuadroBranco := TStringList.Create;
  FCaminhoQuadroBranco := '';
  FTituloQuadroBranco := '';
  FModificadoQuadroBranco := False;

  FTabQuadroBranco := TTabSheet.Create(FPages);
  FTabQuadroBranco.PageControl := FPages;
  FTabQuadroBranco.Caption := 'Quadro Branco';

  // 1. Barra superior (Novo / Abrir / Salvar / Salvar como / Exportar + Desfazer / Refazer locais + contagem)
  FPnlQBTopo := TPanel.Create(Self);
  FPnlQBTopo.Parent := FTabQuadroBranco;
  FPnlQBTopo.Align := alTop;
  FPnlQBTopo.Height := 40;
  FPnlQBTopo.BevelOuter := bvNone;

  FBtnQBNovo := TBotaoPlano.Create(Self);
  FBtnQBNovo.Parent := FPnlQBTopo;
  FBtnQBNovo.SetBounds(10, 6, 54, 28);
  FBtnQBNovo.Caption := 'Novo';
  FBtnQBNovo.Hint := 'Novo quadro branco em branco (Ctrl+N)';
  FBtnQBNovo.ShowHint := True;
  FBtnQBNovo.OnClick := @QBNovoClick;

  FBtnQBAbrir := TBotaoPlano.Create(Self);
  FBtnQBAbrir.Parent := FPnlQBTopo;
  FBtnQBAbrir.SetBounds(68, 6, 62, 28);
  FBtnQBAbrir.Caption := 'Abrir…';
  FBtnQBAbrir.Hint := 'Abrir arquivo de quadro branco (.bfaboard) (Ctrl+O)';
  FBtnQBAbrir.ShowHint := True;
  FBtnQBAbrir.OnClick := @QBAbrirClick;

  FBtnQBSalvar := TBotaoPlano.Create(Self);
  FBtnQBSalvar.Parent := FPnlQBTopo;
  FBtnQBSalvar.SetBounds(134, 6, 58, 28);
  FBtnQBSalvar.Caption := 'Salvar';
  FBtnQBSalvar.Hint := 'Salvar quadro branco (.bfaboard) (Ctrl+S)';
  FBtnQBSalvar.ShowHint := True;
  FBtnQBSalvar.OnClick := @QBSalvarClick;

  FBtnQBSalvarComo := TBotaoPlano.Create(Self);
  FBtnQBSalvarComo.Parent := FPnlQBTopo;
  FBtnQBSalvarComo.SetBounds(196, 6, 94, 28);
  FBtnQBSalvarComo.Caption := 'Salvar como…';
  FBtnQBSalvarComo.Hint := 'Salvar quadro branco com outro nome (Ctrl+Shift+S)';
  FBtnQBSalvarComo.ShowHint := True;
  FBtnQBSalvarComo.OnClick := @QBSalvarComoClick;

  FBtnQBExportar := TBotaoPlano.Create(Self);
  FBtnQBExportar.Parent := FPnlQBTopo;
  FBtnQBExportar.SetBounds(296, 6, 86, 28);
  FBtnQBExportar.Caption := 'Exportar ▾';
  FBtnQBExportar.Hint := 'Exportar Quadro Branco em PNG, JPG, PDF ou SVG';
  FBtnQBExportar.ShowHint := True;
  FBtnQBExportar.OnClick := @QBExportarClick;

  FPopQBExportar := TPopupMenu.Create(Self);
  MI := TMenuItem.Create(FPopQBExportar);
  MI.Caption := 'Exportar PNG…';
  MI.OnClick := @QBExportarPNGClick;
  FPopQBExportar.Items.Add(MI);

  MI := TMenuItem.Create(FPopQBExportar);
  MI.Caption := 'Exportar JPG…';
  MI.OnClick := @QBExportarJPGClick;
  FPopQBExportar.Items.Add(MI);

  MI := TMenuItem.Create(FPopQBExportar);
  MI.Caption := 'Exportar PDF…';
  MI.OnClick := @QBExportarPDFClick;
  FPopQBExportar.Items.Add(MI);

  MI := TMenuItem.Create(FPopQBExportar);
  MI.Caption := 'Exportar SVG (vetorial)…';
  MI.OnClick := @QBExportarSVGClick;
  FPopQBExportar.Items.Add(MI);

  FBtnQBDesfazer := TBotaoPlano.Create(Self);
  FBtnQBDesfazer.Parent := FPnlQBTopo;
  FBtnQBDesfazer.SetBounds(394, 6, 86, 28);
  FBtnQBDesfazer.Caption := '↶ Desfazer';
  FBtnQBDesfazer.Hint := 'Desfazer no Quadro Branco (Ctrl+Z)';
  FBtnQBDesfazer.ShowHint := True;
  FBtnQBDesfazer.OnClick := @QBDesfazerClick;

  FBtnQBRefazer := TBotaoPlano.Create(Self);
  FBtnQBRefazer.Parent := FPnlQBTopo;
  FBtnQBRefazer.SetBounds(484, 6, 82, 28);
  FBtnQBRefazer.Caption := '↷ Refazer';
  FBtnQBRefazer.Hint := 'Refazer no Quadro Branco (Ctrl+Y)';
  FBtnQBRefazer.ShowHint := True;
  FBtnQBRefazer.OnClick := @QBRefazerClick;

  FLblQBContagem := TLabel.Create(Self);
  FLblQBContagem.Parent := FPnlQBTopo;
  FLblQBContagem.Left := 578;
  FLblQBContagem.Top := 12;
  FLblQBContagem.Caption := '0 elementos';

  FLblQBHintTopo := TLabel.Create(Self);
  FLblQBHintTopo.Parent := FPnlQBTopo;
  FLblQBHintTopo.Align := alRight;
  FLblQBHintTopo.Layout := tlCenter;
  FLblQBHintTopo.BorderSpacing.Right := 14;
  FLblQBHintTopo.Caption := 'Arrastar fundo: mover • Ctrl+Arrastar: laço • Shift+Clique: múltipla';

  // 2. Barra contextual de propriedades (exibida quando item selecionado ou ferramenta de criação ativa)
  FPnlQBProps := TPanel.Create(Self);
  FPnlQBProps.Parent := FTabQuadroBranco;
  FPnlQBProps.Align := alTop;
  FPnlQBProps.Top := 40;
  FPnlQBProps.Height := 40;
  FPnlQBProps.BevelOuter := bvNone;

  // Grupo Borda
  FPnlQBGrupoBorda := TPanel.Create(Self);
  FPnlQBGrupoBorda.Parent := FPnlQBProps;
  FPnlQBGrupoBorda.Align := alLeft;
  FPnlQBGrupoBorda.Width := 274;
  FPnlQBGrupoBorda.BevelOuter := bvNone;

  FLblQBBorda := TLabel.Create(Self);
  FLblQBBorda.Parent := FPnlQBGrupoBorda;
  FLblQBBorda.SetBounds(10, 12, 42, 18);
  FLblQBBorda.Caption := 'Borda:';

  XCur := 54;
  for I := 0 to High(QB_CORES_BORDA) do
  begin
    Sw := TBotaoCorSwatchQB.Create(Self);
    Sw.Parent := FPnlQBGrupoBorda;
    Sw.SetBounds(XCur, 8, 23, 23);
    Sw.CorHex := QB_CORES_BORDA[I];
    Sw.EhFundo := False;
    Sw.Tag := I;
    Sw.Hint := 'Borda: ' + QB_NOMES_BORDA[I];
    Sw.OnClick := @QBBordaSwatchClick;
    FBtnsQBBordaCor[I] := Sw;
    Inc(XCur, 24);
  end;

  FBtnQBBordaCustom := TBotaoPlano.Create(Self);
  FBtnQBBordaCustom.Parent := FPnlQBGrupoBorda;
  FBtnQBBordaCustom.SetBounds(XCur + 2, 8, 24, 23);
  FBtnQBBordaCustom.Caption := '…';
  FBtnQBBordaCustom.Hint := 'Escolher outra cor de borda…';
  FBtnQBBordaCustom.ShowHint := True;
  FBtnQBBordaCustom.OnClick := @QBBordaCustomClick;

  // Grupo Fundo
  FPnlQBGrupoFundo := TPanel.Create(Self);
  FPnlQBGrupoFundo.Parent := FPnlQBProps;
  FPnlQBGrupoFundo.Align := alLeft;
  FPnlQBGrupoFundo.Left := 274;
  FPnlQBGrupoFundo.Width := 274;
  FPnlQBGrupoFundo.BevelOuter := bvNone;

  FLblQBFundo := TLabel.Create(Self);
  FLblQBFundo.Parent := FPnlQBGrupoFundo;
  FLblQBFundo.SetBounds(8, 12, 42, 18);
  FLblQBFundo.Caption := 'Fundo:';

  XCur := 52;
  for I := 0 to High(QB_CORES_FUNDO) do
  begin
    Sw := TBotaoCorSwatchQB.Create(Self);
    Sw.Parent := FPnlQBGrupoFundo;
    Sw.SetBounds(XCur, 8, 23, 23);
    Sw.CorHex := QB_CORES_FUNDO[I];
    Sw.EhFundo := True;
    Sw.Tag := I;
    Sw.Hint := 'Fundo: ' + QB_NOMES_FUNDO[I];
    Sw.OnClick := @QBFundoSwatchClick;
    FBtnsQBFundoCor[I] := Sw;
    Inc(XCur, 24);
  end;

  FBtnQBFundoCustom := TBotaoPlano.Create(Self);
  FBtnQBFundoCustom.Parent := FPnlQBGrupoFundo;
  FBtnQBFundoCustom.SetBounds(XCur + 2, 8, 24, 23);
  FBtnQBFundoCustom.Caption := '…';
  FBtnQBFundoCustom.Hint := 'Escolher outra cor de fundo…';
  FBtnQBFundoCustom.ShowHint := True;
  FBtnQBFundoCustom.OnClick := @QBFundoCustomClick;

  // Grupo Espessura
  FPnlQBGrupoTraco := TPanel.Create(Self);
  FPnlQBGrupoTraco.Parent := FPnlQBProps;
  FPnlQBGrupoTraco.Align := alLeft;
  FPnlQBGrupoTraco.Left := 548;
  FPnlQBGrupoTraco.Width := 156;
  FPnlQBGrupoTraco.BevelOuter := bvNone;

  FLblQBTraco := TLabel.Create(Self);
  FLblQBTraco.Parent := FPnlQBGrupoTraco;
  FLblQBTraco.SetBounds(8, 12, 42, 18);
  FLblQBTraco.Caption := 'Traço:';

  XCur := 52;
  for I := 0 to High(QB_ESPESSURAS) do
  begin
    BtnE := TBotaoPlano.Create(Self);
    BtnE.Parent := FPnlQBGrupoTraco;
    BtnE.SetBounds(XCur, 7, 23, 25);
    BtnE.Caption := IntToStr(QB_ESPESSURAS[I]);
    BtnE.Tag := QB_ESPESSURAS[I];
    BtnE.Hint := Format('Espessura %d px', [QB_ESPESSURAS[I]]);
    BtnE.ShowHint := True;
    BtnE.OnClick := @QBEspessuraBtnClick;
    FBtnsQBEsp[I] := BtnE;
    Inc(XCur, 25);
  end;

  // Grupo Estilo de Conector (Reto / Cotovelo)
  FPnlQBGrupoConector := TPanel.Create(Self);
  FPnlQBGrupoConector.Parent := FPnlQBProps;
  FPnlQBGrupoConector.Align := alLeft;
  FPnlQBGrupoConector.Left := 704;
  FPnlQBGrupoConector.Width := 134;
  FPnlQBGrupoConector.BevelOuter := bvNone;

  FBtnQBConReto := TBotaoPlano.Create(Self);
  FBtnQBConReto.Parent := FPnlQBGrupoConector;
  FBtnQBConReto.SetBounds(6, 7, 50, 25);
  FBtnQBConReto.Caption := 'Reto';
  FBtnQBConReto.Tag := Ord(ecqReto);
  FBtnQBConReto.Hint := 'Conector reto';
  FBtnQBConReto.ShowHint := True;
  FBtnQBConReto.OnClick := @QBConectorEstiloClick;

  FBtnQBConOrtogonal := TBotaoPlano.Create(Self);
  FBtnQBConOrtogonal.Parent := FPnlQBGrupoConector;
  FBtnQBConOrtogonal.SetBounds(60, 7, 68, 25);
  FBtnQBConOrtogonal.Caption := 'Cotovelo';
  FBtnQBConOrtogonal.Tag := Ord(ecqOrtogonal);
  FBtnQBConOrtogonal.Hint := 'Conector ortogonal suave (estilo Miro)';
  FBtnQBConOrtogonal.ShowHint := True;
  FBtnQBConOrtogonal.OnClick := @QBConectorEstiloClick;

  // Grupo Ações rápidas de seleção (na barra principal de propriedades)
  FPnlQBGrupoAcoes := TPanel.Create(Self);
  FPnlQBGrupoAcoes.Parent := FPnlQBProps;
  FPnlQBGrupoAcoes.Align := alLeft;
  FPnlQBGrupoAcoes.Left := 838;
  FPnlQBGrupoAcoes.Width := 248;
  FPnlQBGrupoAcoes.BevelOuter := bvNone;

  FBtnQBTexto := TBotaoPlano.Create(Self);
  FBtnQBTexto.Parent := FPnlQBGrupoAcoes;
  FBtnQBTexto.SetBounds(6, 7, 50, 25);
  FBtnQBTexto.Caption := 'Texto';
  FBtnQBTexto.Hint := 'Editar texto do elemento (Enter ou F2)';
  FBtnQBTexto.ShowHint := True;
  FBtnQBTexto.OnClick := @QBTextoClick;

  FBtnQBDuplicar := TBotaoPlano.Create(Self);
  FBtnQBDuplicar.Parent := FPnlQBGrupoAcoes;
  FBtnQBDuplicar.SetBounds(60, 7, 62, 25);
  FBtnQBDuplicar.Caption := 'Duplicar';
  FBtnQBDuplicar.Hint := 'Duplicar elemento selecionado (Ctrl+D)';
  FBtnQBDuplicar.ShowHint := True;
  FBtnQBDuplicar.OnClick := @QBDuplicarClick;

  FBtnQBFrente := TBotaoPlano.Create(Self);
  FBtnQBFrente.Parent := FPnlQBGrupoAcoes;
  FBtnQBFrente.SetBounds(126, 7, 26, 25);
  FBtnQBFrente.Caption := '↑';
  FBtnQBFrente.Hint := 'Trazer para frente';
  FBtnQBFrente.ShowHint := True;
  FBtnQBFrente.OnClick := @QBFrenteClick;

  FBtnQBTras := TBotaoPlano.Create(Self);
  FBtnQBTras.Parent := FPnlQBGrupoAcoes;
  FBtnQBTras.SetBounds(154, 7, 26, 25);
  FBtnQBTras.Caption := '↓';
  FBtnQBTras.Hint := 'Enviar para trás';
  FBtnQBTras.ShowHint := True;
  FBtnQBTras.OnClick := @QBTrasClick;

  FBtnQBExcluir := TBotaoPlano.Create(Self);
  FBtnQBExcluir.Parent := FPnlQBGrupoAcoes;
  FBtnQBExcluir.SetBounds(184, 7, 56, 25);
  FBtnQBExcluir.Caption := 'Excluir';
  FBtnQBExcluir.Hint := 'Excluir elemento selecionado (Delete)';
  FBtnQBExcluir.ShowHint := True;
  FBtnQBExcluir.AlertaHover := True;
  FBtnQBExcluir.OnClick := @QBExcluirClick;

  // 2b. Linha contextual dedicada de Propriedades de Imagem (Recorte, Transformação, Opacidade, Cantos, Brilho/Contraste)
  FPnlQBGrupoImagem := TPanel.Create(Self);
  FPnlQBGrupoImagem.Parent := FTabQuadroBranco;
  FPnlQBGrupoImagem.Align := alTop;
  FPnlQBGrupoImagem.Top := 80;
  FPnlQBGrupoImagem.Height := 38;
  FPnlQBGrupoImagem.BevelOuter := bvNone;
  FPnlQBGrupoImagem.Visible := False;

  FBtnQBRecortar := TBotaoPlano.Create(Self);
  FBtnQBRecortar.Parent := FPnlQBGrupoImagem;
  FBtnQBRecortar.SetBounds(8, 6, 78, 25);
  FBtnQBRecortar.Caption := '✂ Recortar';
  FBtnQBRecortar.Hint := 'Recortar imagem (duplo clique na imagem ou Enter para concluir)';
  FBtnQBRecortar.ShowHint := True;
  FBtnQBRecortar.OnClick := @QBRecortarClick;

  FBtnQBRestaurarCrop := TBotaoPlano.Create(Self);
  FBtnQBRestaurarCrop.Parent := FPnlQBGrupoImagem;
  FBtnQBRestaurarCrop.SetBounds(90, 6, 74, 25);
  FBtnQBRestaurarCrop.Caption := '↺ Restaurar';
  FBtnQBRestaurarCrop.Hint := 'Restaurar recorte original (0,0,0,0)';
  FBtnQBRestaurarCrop.ShowHint := True;
  FBtnQBRestaurarCrop.OnClick := @QBRestaurarCropClick;

  FBtnQBCancelarCrop := TBotaoPlano.Create(Self);
  FBtnQBCancelarCrop.Parent := FPnlQBGrupoImagem;
  FBtnQBCancelarCrop.SetBounds(168, 6, 74, 25);
  FBtnQBCancelarCrop.Caption := '✕ Cancelar';
  FBtnQBCancelarCrop.Hint := 'Cancelar recorte (Esc)';
  FBtnQBCancelarCrop.ShowHint := True;
  FBtnQBCancelarCrop.Visible := False;
  FBtnQBCancelarCrop.OnClick := @QBCancelarCropClick;

  FLblQBCropDica := TLabel.Create(Self);
  FLblQBCropDica.Parent := FPnlQBGrupoImagem;
  FLblQBCropDica.SetBounds(252, 11, 420, 18);
  FLblQBCropDica.Caption := 'Arraste as alças de recorte • Enter ou clique fora: concluir • Esc: cancelar';
  FLblQBCropDica.Visible := False;

  FBtnQBGirarEsq := TBotaoPlano.Create(Self);
  FBtnQBGirarEsq.Parent := FPnlQBGrupoImagem;
  FBtnQBGirarEsq.SetBounds(170, 6, 44, 25);
  FBtnQBGirarEsq.Caption := '↶ 90°';
  FBtnQBGirarEsq.Hint := 'Girar imagem -90°';
  FBtnQBGirarEsq.ShowHint := True;
  FBtnQBGirarEsq.OnClick := @QBGirarEsqClick;

  FBtnQBGirarDir := TBotaoPlano.Create(Self);
  FBtnQBGirarDir.Parent := FPnlQBGrupoImagem;
  FBtnQBGirarDir.SetBounds(216, 6, 44, 25);
  FBtnQBGirarDir.Caption := '↷ 90°';
  FBtnQBGirarDir.Hint := 'Girar imagem +90°';
  FBtnQBGirarDir.ShowHint := True;
  FBtnQBGirarDir.OnClick := @QBGirarDirClick;

  FBtnQBEspelharH := TBotaoPlano.Create(Self);
  FBtnQBEspelharH.Parent := FPnlQBGrupoImagem;
  FBtnQBEspelharH.SetBounds(264, 6, 34, 25);
  FBtnQBEspelharH.Caption := '⇄ H';
  FBtnQBEspelharH.Hint := 'Espelhar horizontalmente';
  FBtnQBEspelharH.ShowHint := True;
  FBtnQBEspelharH.OnClick := @QBEspelharHClick;

  FBtnQBEspelharV := TBotaoPlano.Create(Self);
  FBtnQBEspelharV.Parent := FPnlQBGrupoImagem;
  FBtnQBEspelharV.SetBounds(300, 6, 34, 25);
  FBtnQBEspelharV.Caption := '⇅ V';
  FBtnQBEspelharV.Hint := 'Espelhar verticalmente';
  FBtnQBEspelharV.ShowHint := True;
  FBtnQBEspelharV.OnClick := @QBEspelharVClick;

  FLblQBOpacidade := TLabel.Create(Self);
  FLblQBOpacidade.Parent := FPnlQBGrupoImagem;
  FLblQBOpacidade.SetBounds(342, 11, 34, 18);
  FLblQBOpacidade.Caption := 'Opac:';

  XCur := 378;
  for I := 0 to 3 do
  begin
    BtnE := TBotaoPlano.Create(Self);
    BtnE.Parent := FPnlQBGrupoImagem;
    BtnE.SetBounds(XCur, 6, 34, 25);
    BtnE.Tag := (I + 1) * 25;
    BtnE.Caption := Format('%d%%', [(I + 1) * 25]);
    BtnE.Hint := Format('Opacidade %d%%', [(I + 1) * 25]);
    BtnE.ShowHint := True;
    BtnE.OnClick := @QBOpacidadeBtnClick;
    FBtnsQBOpacidade[I] := BtnE;
    Inc(XCur, 36);
  end;

  FLblQBCantos := TLabel.Create(Self);
  FLblQBCantos.Parent := FPnlQBGrupoImagem;
  FLblQBCantos.SetBounds(528, 11, 44, 18);
  FLblQBCantos.Caption := 'Cantos:';

  FBtnQBCantos := TBotaoPlano.Create(Self);
  FBtnQBCantos.Parent := FPnlQBGrupoImagem;
  FBtnQBCantos.SetBounds(574, 6, 86, 25);
  FBtnQBCantos.Caption := 'Reto ▾';
  FBtnQBCantos.Hint := 'Cantos arredondados ou máscara circular';
  FBtnQBCantos.ShowHint := True;
  FBtnQBCantos.OnClick := @QBCantosBtnClick;

  FPopQBCantos := TPopupMenu.Create(Self);
  MI := TMenuItem.Create(FPopQBCantos);
  MI.Caption := 'Reto (0%)';
  MI.Tag := 0;
  MI.RadioItem := True;
  MI.OnClick := @QBCantosMenuItemClick;
  FPopQBCantos.Items.Add(MI);

  MI := TMenuItem.Create(FPopQBCantos);
  MI.Caption := 'Suave (8%)';
  MI.Tag := 8;
  MI.RadioItem := True;
  MI.OnClick := @QBCantosMenuItemClick;
  FPopQBCantos.Items.Add(MI);

  MI := TMenuItem.Create(FPopQBCantos);
  MI.Caption := 'Arredondado (20%)';
  MI.Tag := 20;
  MI.RadioItem := True;
  MI.OnClick := @QBCantosMenuItemClick;
  FPopQBCantos.Items.Add(MI);

  MI := TMenuItem.Create(FPopQBCantos);
  MI.Caption := 'Circular (50%)';
  MI.Tag := 50;
  MI.RadioItem := True;
  MI.OnClick := @QBCantosMenuItemClick;
  FPopQBCantos.Items.Add(MI);

  FLblQBBrilho := TLabel.Create(Self);
  FLblQBBrilho.Parent := FPnlQBGrupoImagem;
  FLblQBBrilho.SetBounds(668, 11, 38, 18);
  FLblQBBrilho.Caption := 'Brilho:';

  FBtnQBBrilhoMenos := TBotaoPlano.Create(Self);
  FBtnQBBrilhoMenos.Parent := FPnlQBGrupoImagem;
  FBtnQBBrilhoMenos.SetBounds(708, 6, 22, 25);
  FBtnQBBrilhoMenos.Caption := '-';
  FBtnQBBrilhoMenos.Tag := -10;
  FBtnQBBrilhoMenos.Hint := 'Diminuir brilho (-10)';
  FBtnQBBrilhoMenos.ShowHint := True;
  FBtnQBBrilhoMenos.OnClick := @QBBrilhoAjustarClick;

  FLblQBBrilhoVal := TLabel.Create(Self);
  FLblQBBrilhoVal.Parent := FPnlQBGrupoImagem;
  FLblQBBrilhoVal.AutoSize := False;
  FLblQBBrilhoVal.Alignment := taCenter;
  FLblQBBrilhoVal.SetBounds(731, 11, 30, 18);
  FLblQBBrilhoVal.Caption := '0';

  FBtnQBBrilhoMais := TBotaoPlano.Create(Self);
  FBtnQBBrilhoMais.Parent := FPnlQBGrupoImagem;
  FBtnQBBrilhoMais.SetBounds(762, 6, 22, 25);
  FBtnQBBrilhoMais.Caption := '+';
  FBtnQBBrilhoMais.Tag := 10;
  FBtnQBBrilhoMais.Hint := 'Aumentar brilho (+10)';
  FBtnQBBrilhoMais.ShowHint := True;
  FBtnQBBrilhoMais.OnClick := @QBBrilhoAjustarClick;

  FLblQBContraste := TLabel.Create(Self);
  FLblQBContraste.Parent := FPnlQBGrupoImagem;
  FLblQBContraste.SetBounds(792, 11, 40, 18);
  FLblQBContraste.Caption := 'Contr:';

  FBtnQBContrasteMenos := TBotaoPlano.Create(Self);
  FBtnQBContrasteMenos.Parent := FPnlQBGrupoImagem;
  FBtnQBContrasteMenos.SetBounds(834, 6, 22, 25);
  FBtnQBContrasteMenos.Caption := '-';
  FBtnQBContrasteMenos.Tag := -10;
  FBtnQBContrasteMenos.Hint := 'Diminuir contraste (-10)';
  FBtnQBContrasteMenos.ShowHint := True;
  FBtnQBContrasteMenos.OnClick := @QBContrasteAjustarClick;

  FLblQBContrasteVal := TLabel.Create(Self);
  FLblQBContrasteVal.Parent := FPnlQBGrupoImagem;
  FLblQBContrasteVal.AutoSize := False;
  FLblQBContrasteVal.Alignment := taCenter;
  FLblQBContrasteVal.SetBounds(857, 11, 30, 18);
  FLblQBContrasteVal.Caption := '0';

  FBtnQBContrasteMais := TBotaoPlano.Create(Self);
  FBtnQBContrasteMais.Parent := FPnlQBGrupoImagem;
  FBtnQBContrasteMais.SetBounds(888, 6, 22, 25);
  FBtnQBContrasteMais.Caption := '+';
  FBtnQBContrasteMais.Tag := 10;
  FBtnQBContrasteMais.Hint := 'Aumentar contraste (+10)';
  FBtnQBContrasteMais.ShowHint := True;
  FBtnQBContrasteMais.OnClick := @QBContrasteAjustarClick;

  FBtnQBZerarAjustes := TBotaoPlano.Create(Self);
  FBtnQBZerarAjustes.Parent := FPnlQBGrupoImagem;
  FBtnQBZerarAjustes.SetBounds(916, 6, 48, 25);
  FBtnQBZerarAjustes.Caption := 'Zerar';
  FBtnQBZerarAjustes.Hint := 'Zerar brilho e contraste (0 / 0)';
  FBtnQBZerarAjustes.ShowHint := True;
  FBtnQBZerarAjustes.OnClick := @QBZerarAjustesClick;

  // 3. Barra vertical fina à esquerda (estilo Miro)
  FPnlQBFerramentas := TPanel.Create(Self);
  FPnlQBFerramentas.Parent := FTabQuadroBranco;
  FPnlQBFerramentas.Align := alLeft;
  FPnlQBFerramentas.Width := 54;
  FPnlQBFerramentas.BevelOuter := bvNone;

  for I := 0 to High(QB_FERRAMENTAS_ORDEM) do
  begin
    BtnF := TBotaoFerramentaQB.Create(Self);
    BtnF.Parent := FPnlQBFerramentas;
    BtnF.SetBounds(7, 10 + I * 42, 40, 36);
    BtnF.Ferramenta := QB_FERRAMENTAS_ORDEM[I];
    BtnF.Tag := Ord(QB_FERRAMENTAS_ORDEM[I]);
    BtnF.Hint := QB_FERRAMENTAS_HINTS[I];
    BtnF.OnClick := @QBFerramentaBtnClick;
    FBtnsQBFerramenta[I] := BtnF;
  end;

  FBtnQBInserirImagem := TBotaoFerramentaQB.Create(Self);
  FBtnQBInserirImagem.Parent := FPnlQBFerramentas;
  FBtnQBInserirImagem.SetBounds(7, 10 + Length(QB_FERRAMENTAS_ORDEM) * 42, 40, 36);
  FBtnQBInserirImagem.EhAcaoImagem := True;
  FBtnQBInserirImagem.Hint := 'Inserir imagem PNG/JPG (I)';
  FBtnQBInserirImagem.OnClick := @QBInserirImagemClick;

  // 4. Host do Canvas + controles compactos de Zoom/Grade/Snap flutuando no canto inferior direito
  FPnlQBCanvasHost := TPanel.Create(Self);
  FPnlQBCanvasHost.Parent := FTabQuadroBranco;
  FPnlQBCanvasHost.Align := alClient;
  FPnlQBCanvasHost.BevelOuter := bvNone;
  FPnlQBCanvasHost.OnResize := @QBCanvasHostResize;

  FCanvasQuadroBrancoIndep := TQuadroLivreCanvas.Create(Self);
  FCanvasQuadroBrancoIndep.Parent := FPnlQBCanvasHost;
  FCanvasQuadroBrancoIndep.Align := alClient;
  FCanvasQuadroBrancoIndep.Caso := FCasoQuadroBrancoIndep;
  FCanvasQuadroBrancoIndep.OnCapturarSnapshot := @QBCapturarSnapshot;
  FCanvasQuadroBrancoIndep.OnRegistrarUndo := @QBRegistrarUndo;
  FCanvasQuadroBrancoIndep.OnAlterado := @QBCanvasAlterado;
  FCanvasQuadroBrancoIndep.OnSelecaoAlterada := @QBCanvasSelecaoAlterada;
  FCanvasQuadroBrancoIndep.OnFerramentaAlterada := @QBCanvasFerramentaAlterada;
  FCanvasQuadroBrancoIndep.OnZoomAlterado := @QBCanvasZoomAlterado;
  FCanvasQuadroBrancoIndep.OnEditarTexto := @QBCanvasEditarTexto;

  FPnlQBZoom := TPanel.Create(Self);
  FPnlQBZoom.Parent := FPnlQBCanvasHost;
  FPnlQBZoom.Height := 36;
  FPnlQBZoom.Width := 312;
  FPnlQBZoom.BevelOuter := bvNone;
  FPnlQBZoom.BorderStyle := bsSingle;

  FBtnQBGrade := TBotaoPlano.Create(Self);
  FBtnQBGrade.Parent := FPnlQBZoom;
  FBtnQBGrade.SetBounds(5, 4, 52, 26);
  FBtnQBGrade.Caption := 'Grade';
  FBtnQBGrade.Hint := 'Exibir ou ocultar grade de fundo';
  FBtnQBGrade.ShowHint := True;
  FBtnQBGrade.OnClick := @QBGradeClick;

  FBtnQBSnap := TBotaoPlano.Create(Self);
  FBtnQBSnap.Parent := FPnlQBZoom;
  FBtnQBSnap.SetBounds(61, 4, 46, 26);
  FBtnQBSnap.Caption := 'Snap';
  FBtnQBSnap.Hint := 'Alinhar elementos automaticamente à grade';
  FBtnQBSnap.ShowHint := True;
  FBtnQBSnap.OnClick := @QBSnapClick;

  FBtnQBZoomOut := TBotaoPlano.Create(Self);
  FBtnQBZoomOut.Parent := FPnlQBZoom;
  FBtnQBZoomOut.SetBounds(115, 4, 28, 26);
  FBtnQBZoomOut.Caption := '−';
  FBtnQBZoomOut.Hint := 'Diminuir zoom (-)';
  FBtnQBZoomOut.ShowHint := True;
  FBtnQBZoomOut.OnClick := @QBZoomOutClick;

  FBtnQBZoomPct := TBotaoPlano.Create(Self);
  FBtnQBZoomPct.Parent := FPnlQBZoom;
  FBtnQBZoomPct.SetBounds(145, 4, 54, 26);
  FBtnQBZoomPct.Caption := '100%';
  FBtnQBZoomPct.Hint := 'Clique para redefinir o zoom para 100%';
  FBtnQBZoomPct.ShowHint := True;
  FBtnQBZoomPct.OnClick := @QBZoomPctClick;

  FBtnQBZoomIn := TBotaoPlano.Create(Self);
  FBtnQBZoomIn.Parent := FPnlQBZoom;
  FBtnQBZoomIn.SetBounds(201, 4, 28, 26);
  FBtnQBZoomIn.Caption := '+';
  FBtnQBZoomIn.Hint := 'Aumentar zoom (+)';
  FBtnQBZoomIn.ShowHint := True;
  FBtnQBZoomIn.OnClick := @QBZoomInClick;

  FBtnQBAjustar := TBotaoPlano.Create(Self);
  FBtnQBAjustar.Parent := FPnlQBZoom;
  FBtnQBAjustar.SetBounds(233, 4, 72, 26);
  FBtnQBAjustar.Caption := 'Ajustar';
  FBtnQBAjustar.Hint := 'Ajustar todos os elementos à tela (0)';
  FBtnQBAjustar.ShowHint := True;
  FBtnQBAjustar.OnClick := @QBAjustarClick;

  FPnlQBZoom.BringToFront;
  AplicarEstiloQuadroBranco;
  AtualizarTituloAbaQuadroBranco;
  AtualizarEstadoUIQuadroBranco;
  ReposicionarPainelZoomQB;
end;

procedure TFormPrincipal.ReposicionarPainelZoomQB;
begin
  if (FPnlQBCanvasHost = nil) or (FPnlQBZoom = nil) then Exit;
  FPnlQBZoom.Left := Max(8, FPnlQBCanvasHost.ClientWidth - FPnlQBZoom.Width - 14);
  FPnlQBZoom.Top := Max(8, FPnlQBCanvasHost.ClientHeight - FPnlQBZoom.Height - 14);
  FPnlQBZoom.BringToFront;
end;

procedure TFormPrincipal.QBCanvasHostResize(Sender: TObject);
begin
  ReposicionarPainelZoomQB;
end;

procedure TFormPrincipal.AplicarEstiloQuadroBranco;
var
  Escuro: Boolean;
  Tam, I: Integer;
  CorFundo, CorPainel, CorPainelSec, CorTexto, CorTextoSec: TColor;

  procedure EstilizarBtn(B: TBotaoPlano);
  begin
    if B = nil then Exit;
    B.TemaEscuro := Escuro;
    B.Font.Name := NomeFonteSistema;
    B.Font.Size := Max(8, Tam - 1);
  end;

  procedure EstilizarLbl(L: TLabel; Secundario: Boolean);
  begin
    if L = nil then Exit;
    L.Font.Name := NomeFonteSistema;
    L.Font.Size := Max(8, Tam - 1);
    if Secundario then
      L.Font.Color := CorTextoSec
    else
      L.Font.Color := CorTexto;
  end;
begin
  if FTabQuadroBranco = nil then Exit;
  Escuro := (FDoc <> nil) and FDoc.Configuracoes.TemaEscuro;
  if FDoc <> nil then
    Tam := FDoc.Configuracoes.TamanhoFonte
  else
    Tam := 10;
  Tam := EnsureRange(Tam, 9, 16);

  if Escuro then
  begin
    CorFundo     := $001E1916;
    CorPainel    := $0027211E;
    CorPainelSec := $002C2622;
    CorTexto     := $00F5F0EB;
    CorTextoSec  := $00B5B0AA;
  end
  else
  begin
    CorFundo     := $00FAF8F5;
    CorPainel    := $00F3EFE9;
    CorPainelSec := $00ECE6DE;
    CorTexto     := $00241D17;
    CorTextoSec  := $006A6660;
  end;

  FTabQuadroBranco.Color := CorFundo;

  if FPnlQBTopo <> nil then FPnlQBTopo.Color := CorPainel;
  if FPnlQBProps <> nil then FPnlQBProps.Color := CorPainelSec;
  if FPnlQBGrupoBorda <> nil then FPnlQBGrupoBorda.Color := CorPainelSec;
  if FPnlQBGrupoFundo <> nil then FPnlQBGrupoFundo.Color := CorPainelSec;
  if FPnlQBGrupoTraco <> nil then FPnlQBGrupoTraco.Color := CorPainelSec;
  if FPnlQBGrupoConector <> nil then FPnlQBGrupoConector.Color := CorPainelSec;
  if FPnlQBGrupoImagem <> nil then FPnlQBGrupoImagem.Color := CorPainelSec;
  if FPnlQBGrupoAcoes <> nil then FPnlQBGrupoAcoes.Color := CorPainelSec;
  if FPnlQBFerramentas <> nil then FPnlQBFerramentas.Color := CorPainel;
  if FPnlQBCanvasHost <> nil then FPnlQBCanvasHost.Color := CorFundo;
  if FPnlQBZoom <> nil then FPnlQBZoom.Color := CorPainel;

  EstilizarLbl(FLblQBContagem, True);
  EstilizarLbl(FLblQBHintTopo, True);
  EstilizarLbl(FLblQBBorda, False);
  EstilizarLbl(FLblQBFundo, False);
  EstilizarLbl(FLblQBTraco, False);
  EstilizarLbl(FLblQBOpacidade, False);
  EstilizarLbl(FLblQBCropDica, True);
  EstilizarLbl(FLblQBCantos, False);
  EstilizarLbl(FLblQBBrilho, False);
  EstilizarLbl(FLblQBBrilhoVal, False);
  EstilizarLbl(FLblQBContraste, False);
  EstilizarLbl(FLblQBContrasteVal, False);

  EstilizarBtn(FBtnQBNovo);
  EstilizarBtn(FBtnQBAbrir);
  EstilizarBtn(FBtnQBSalvar);
  EstilizarBtn(FBtnQBSalvarComo);
  EstilizarBtn(FBtnQBExportar);
  EstilizarBtn(FBtnQBDesfazer);
  EstilizarBtn(FBtnQBRefazer);
  EstilizarBtn(FBtnQBBordaCustom);
  EstilizarBtn(FBtnQBFundoCustom);
  EstilizarBtn(FBtnQBConReto);
  EstilizarBtn(FBtnQBConOrtogonal);
  EstilizarBtn(FBtnQBRecortar);
  EstilizarBtn(FBtnQBRestaurarCrop);
  EstilizarBtn(FBtnQBCancelarCrop);
  EstilizarBtn(FBtnQBGirarEsq);
  EstilizarBtn(FBtnQBGirarDir);
  EstilizarBtn(FBtnQBEspelharH);
  EstilizarBtn(FBtnQBEspelharV);
  EstilizarBtn(FBtnQBCantos);
  EstilizarBtn(FBtnQBBrilhoMenos);
  EstilizarBtn(FBtnQBBrilhoMais);
  EstilizarBtn(FBtnQBContrasteMenos);
  EstilizarBtn(FBtnQBContrasteMais);
  EstilizarBtn(FBtnQBZerarAjustes);
  EstilizarBtn(FBtnQBTexto);
  EstilizarBtn(FBtnQBDuplicar);
  EstilizarBtn(FBtnQBFrente);
  EstilizarBtn(FBtnQBTras);
  EstilizarBtn(FBtnQBExcluir);
  EstilizarBtn(FBtnQBGrade);
  EstilizarBtn(FBtnQBSnap);
  EstilizarBtn(FBtnQBZoomOut);
  EstilizarBtn(FBtnQBZoomPct);
  EstilizarBtn(FBtnQBZoomIn);
  EstilizarBtn(FBtnQBAjustar);

  for I := 0 to High(FBtnsQBEsp) do
    EstilizarBtn(FBtnsQBEsp[I]);
  for I := 0 to High(FBtnsQBOpacidade) do
    EstilizarBtn(FBtnsQBOpacidade[I]);
  for I := 0 to High(FBtnsQBFerramenta) do
    if FBtnsQBFerramenta[I] <> nil then
      FBtnsQBFerramenta[I].TemaEscuro := Escuro;
  if FBtnQBInserirImagem <> nil then
    FBtnQBInserirImagem.TemaEscuro := Escuro;
  for I := 0 to High(FBtnsQBBordaCor) do
    if FBtnsQBBordaCor[I] <> nil then
      FBtnsQBBordaCor[I].TemaEscuro := Escuro;
  for I := 0 to High(FBtnsQBFundoCor) do
    if FBtnsQBFundoCor[I] <> nil then
      FBtnsQBFundoCor[I].TemaEscuro := Escuro;

  if FCanvasQuadroBrancoIndep <> nil then
  begin
    FCanvasQuadroBrancoIndep.TemaEscuro := Escuro;
    FCanvasQuadroBrancoIndep.TamanhoFonteBase := Tam;
  end;
end;

procedure TFormPrincipal.AtualizarTituloAbaQuadroBranco;
begin
  if FTabQuadroBranco = nil then Exit;
  if FModificadoQuadroBranco then
    FTabQuadroBranco.Caption := 'Quadro Branco *'
  else
    FTabQuadroBranco.Caption := 'Quadro Branco';
end;

procedure TFormPrincipal.MarcarModificadoQuadroBranco(AModificado: Boolean);
begin
  FModificadoQuadroBranco := AModificado;
  AtualizarTituloAbaQuadroBranco;
end;

function TFormPrincipal.QBConfirmarDescartarAlteracoes: Boolean;
var
  Resp: TModalResult;
begin
  Result := True;
  if not FModificadoQuadroBranco then Exit;
  Resp := MessageDlg(
    'Quadro Branco — alterações não salvas',
    'O Quadro Branco possui alterações não salvas. Deseja salvar antes de continuar?',
    mtConfirmation,
    [mbYes, mbNo, mbCancel],
    0
  );
  if Resp = mrYes then
    Result := QBExecutarSalvar(False)
  else if Resp = mrNo then
    Result := True
  else
    Result := False;
end;

function TFormPrincipal.QBNomeBaseSugerido: string;
var
  S: string;
begin
  if Trim(FCaminhoQuadroBranco) <> '' then
    S := ChangeFileExt(ExtractFileName(FCaminhoQuadroBranco), '')
  else if Trim(FTituloQuadroBranco) <> '' then
    S := Trim(FTituloQuadroBranco)
  else
    S := 'quadro-branco';
  if Trim(S) = '' then
    S := 'quadro-branco';
  Result := S;
end;

function TFormPrincipal.QBSalvarEmCaminho(const Caminho: string): Boolean;
var
  TituloArq: string;
begin
  Result := False;
  if (FCasoQuadroBrancoIndep = nil) or (Trim(Caminho) = '') then Exit;
  TituloArq := ChangeFileExt(ExtractFileName(Caminho), '');
  if Trim(TituloArq) = '' then
    TituloArq := 'Quadro Branco';
  try
    SalvarQuadroBranco(FCasoQuadroBrancoIndep, Caminho, TituloArq);
    FCaminhoQuadroBranco := Caminho;
    FTituloQuadroBranco := TituloArq;
    MarcarModificadoQuadroBranco(False);
    AtualizarEstadoUIQuadroBranco;
    Result := True;
  except
    on E: Exception do
      MessageDlg('Erro ao salvar Quadro Branco', E.Message, mtError, [mbOK], 0);
  end;
end;

function TFormPrincipal.QBExecutarSalvar(ForcarComo: Boolean): Boolean;
var
  SD: TSaveDialog;
  CaminhoFinal: string;
begin
  Result := False;
  if (not ForcarComo) and (Trim(FCaminhoQuadroBranco) <> '') then
    Exit(QBSalvarEmCaminho(FCaminhoQuadroBranco));

  SD := TSaveDialog.Create(Self);
  try
    SD.Title := 'Salvar Quadro Branco';
    SD.Filter := 'Quadro Branco BFA (*.bfaboard)|*.bfaboard|JSON (*.json)|*.json|Todos os arquivos (*.*)|*.*';
    SD.DefaultExt := 'bfaboard';
    SD.Options := SD.Options + [ofOverwritePrompt];
    if Trim(FCaminhoQuadroBranco) <> '' then
    begin
      SD.InitialDir := ExtractFilePath(FCaminhoQuadroBranco);
      SD.FileName := ExtractFileName(FCaminhoQuadroBranco);
    end
    else
      SD.FileName := QBNomeBaseSugerido + '.bfaboard';
    if SD.Execute then
    begin
      CaminhoFinal := SD.FileName;
      if ExtractFileExt(CaminhoFinal) = '' then
        CaminhoFinal := CaminhoFinal + '.bfaboard';
      Result := QBSalvarEmCaminho(CaminhoFinal);
    end;
  finally
    SD.Free;
  end;
end;

procedure TFormPrincipal.PagesMainChange(Sender: TObject);
begin
  if (FPages <> nil) and (FTabQuadroBranco <> nil) and (FPages.ActivePage = FTabQuadroBranco) then
    ReposicionarPainelZoomQB;
end;

procedure TFormPrincipal.QBNovoClick(Sender: TObject);
begin
  if not QBConfirmarDescartarAlteracoes then Exit;
  if FCasoQuadroBrancoIndep <> nil then
  begin
    FCasoQuadroBrancoIndep.QuadroLivre.Clear;
    FCasoQuadroBrancoIndep.CamposExtras.Clear;
    FCasoQuadroBrancoIndep.Codigo := 'Quadro Branco';
  end;
  if FUndoQuadroBranco <> nil then FUndoQuadroBranco.Clear;
  if FRedoQuadroBranco <> nil then FRedoQuadroBranco.Clear;
  FCaminhoQuadroBranco := '';
  FTituloQuadroBranco := '';
  if FCanvasQuadroBrancoIndep <> nil then
  begin
    FCanvasQuadroBrancoIndep.LimparCacheImagens;
    FCanvasQuadroBrancoIndep.LimparSelecaoEInteracao;
    FCanvasQuadroBrancoIndep.ResetZoom;
  end;
  MarcarModificadoQuadroBranco(False);
  AtualizarEstadoUIQuadroBranco;
end;

procedure TFormPrincipal.QBAbrirClick(Sender: TObject);
var
  OD: TOpenDialog;
  TituloLido: string;
begin
  if not QBConfirmarDescartarAlteracoes then Exit;
  if FCasoQuadroBrancoIndep = nil then Exit;

  OD := TOpenDialog.Create(Self);
  try
    OD.Title := 'Abrir Quadro Branco';
    OD.Filter := 'Quadro Branco BFA (*.bfaboard;*.json)|*.bfaboard;*.json|Todos os arquivos (*.*)|*.*';
    if Trim(FCaminhoQuadroBranco) <> '' then
      OD.InitialDir := ExtractFilePath(FCaminhoQuadroBranco);
    if OD.Execute then
    begin
      try
        CarregarQuadroBranco(OD.FileName, FCasoQuadroBrancoIndep, TituloLido);
        AtualizarConectoresVinculadosQL(FCasoQuadroBrancoIndep);
        FCaminhoQuadroBranco := OD.FileName;
        FTituloQuadroBranco := TituloLido;
        if FUndoQuadroBranco <> nil then FUndoQuadroBranco.Clear;
        if FRedoQuadroBranco <> nil then FRedoQuadroBranco.Clear;
        if FCanvasQuadroBrancoIndep <> nil then
        begin
          FCanvasQuadroBrancoIndep.LimparCacheImagens;
          FCanvasQuadroBrancoIndep.LimparSelecaoEInteracao;
          FCanvasQuadroBrancoIndep.AjustarTela;
        end;
        MarcarModificadoQuadroBranco(False);
        AtualizarEstadoUIQuadroBranco;
      except
        on E: Exception do
          MessageDlg('Erro ao abrir Quadro Branco', E.Message, mtError, [mbOK], 0);
      end;
    end;
  finally
    OD.Free;
  end;
end;

procedure TFormPrincipal.QBSalvarClick(Sender: TObject);
begin
  QBExecutarSalvar(False);
end;

procedure TFormPrincipal.QBSalvarComoClick(Sender: TObject);
begin
  QBExecutarSalvar(True);
end;

procedure TFormPrincipal.QBExportarClick(Sender: TObject);
var
  Pt: TPoint;
begin
  if (FPopQBExportar = nil) or (FBtnQBExportar = nil) then Exit;
  Pt := FBtnQBExportar.ClientToScreen(Point(0, FBtnQBExportar.Height));
  FPopQBExportar.Popup(Pt.X, Pt.Y);
end;

procedure TFormPrincipal.QBExportarSVGClick(Sender: TObject);
var
  SD: TSaveDialog;
  TemaEsc: Boolean;
begin
  if (FCasoQuadroBrancoIndep = nil) or (FCasoQuadroBrancoIndep.QuadroLivre.Count = 0) then
  begin
    MessageDlg('Quadro Branco vazio', 'Adicione ao menos um elemento no Quadro Branco antes de exportar.', mtInformation, [mbOK], 0);
    Exit;
  end;
  TemaEsc := (FCanvasQuadroBrancoIndep <> nil) and FCanvasQuadroBrancoIndep.TemaEscuro;
  SD := TSaveDialog.Create(Self);
  try
    SD.Title := 'Exportar Quadro Branco (SVG)';
    SD.Filter := 'SVG vetorial (*.svg)|*.svg';
    SD.DefaultExt := 'svg';
    SD.Options := SD.Options + [ofOverwritePrompt];
    SD.FileName := QBNomeBaseSugerido + '.svg';
    if SD.Execute then
    begin
      try
        ExportarQuadroLivreSVG(FCasoQuadroBrancoIndep, SD.FileName, TemaEsc);
      except
        on E: Exception do
          MessageDlg('Erro ao exportar SVG', E.Message, mtError, [mbOK], 0);
      end;
    end;
  finally
    SD.Free;
  end;
end;

procedure TFormPrincipal.QBExportarPNGClick(Sender: TObject);
begin
  QBExecutarExportarRaster(True);
end;

procedure TFormPrincipal.QBExportarJPGClick(Sender: TObject);
begin
  QBExecutarExportarRaster(False);
end;

procedure TFormPrincipal.QBExecutarExportarRaster(ComoPNG: Boolean);
var
  Dlg: TForm;
  LblEsc, LblFundo: TLabel;
  CboEsc, CboFundo: TComboBox;
  BtnOk, BtnCanc: TButton;
  SD: TSaveDialog;
  TemaEsc, FundoTransp, FundoBranco: Boolean;
  Escala: Integer;
begin
  if (FCasoQuadroBrancoIndep = nil) or (FCasoQuadroBrancoIndep.QuadroLivre.Count = 0) then
  begin
    MessageDlg('Quadro Branco vazio', 'Adicione ao menos um elemento no Quadro Branco antes de exportar.', mtInformation, [mbOK], 0);
    Exit;
  end;

  Escala := 2;
  TemaEsc := (FCanvasQuadroBrancoIndep <> nil) and FCanvasQuadroBrancoIndep.TemaEscuro;
  FundoTransp := False;
  FundoBranco := False;

  Dlg := TForm.CreateNew(Self);
  try
    if ComoPNG then
      Dlg.Caption := 'Exportar Quadro Branco (PNG)'
    else
      Dlg.Caption := 'Exportar Quadro Branco (JPG)';
    Dlg.Position := poScreenCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 376;
    Dlg.ClientHeight := 162;

    LblEsc := TLabel.Create(Dlg);
    LblEsc.Parent := Dlg;
    LblEsc.SetBounds(16, 20, 100, 20);
    LblEsc.Caption := 'Resolução:';

    CboEsc := TComboBox.Create(Dlg);
    CboEsc.Parent := Dlg;
    CboEsc.SetBounds(124, 16, 232, 26);
    CboEsc.Style := csDropDownList;
    CboEsc.Items.Add('1x (padrão)');
    CboEsc.Items.Add('2x (alta nitidez — recomendado)');
    CboEsc.Items.Add('3x (muito alta)');
    CboEsc.Items.Add('4x (impressão)');
    CboEsc.ItemIndex := 1;

    LblFundo := TLabel.Create(Dlg);
    LblFundo.Parent := Dlg;
    LblFundo.SetBounds(16, 58, 100, 20);
    LblFundo.Caption := 'Fundo:';

    CboFundo := TComboBox.Create(Dlg);
    CboFundo.Parent := Dlg;
    CboFundo.SetBounds(124, 54, 232, 26);
    CboFundo.Style := csDropDownList;
    if ComoPNG then
    begin
      CboFundo.Items.Add('Transparente (sem fundo)');
      CboFundo.Items.Add('Branco sólido');
      CboFundo.Items.Add('Cor do tema claro');
      CboFundo.Items.Add('Cor do tema escuro');
      CboFundo.ItemIndex := 0;
    end
    else
    begin
      CboFundo.Items.Add('Branco sólido');
      CboFundo.Items.Add('Cor do tema claro');
      CboFundo.Items.Add('Cor do tema escuro');
      if TemaEsc then CboFundo.ItemIndex := 2 else CboFundo.ItemIndex := 0;
    end;

    BtnOk := TButton.Create(Dlg);
    BtnOk.Parent := Dlg;
    BtnOk.SetBounds(184, 114, 84, 30);
    BtnOk.Caption := 'Exportar…';
    BtnOk.ModalResult := mrOk;
    BtnOk.Default := True;

    BtnCanc := TButton.Create(Dlg);
    BtnCanc.Parent := Dlg;
    BtnCanc.SetBounds(274, 114, 82, 30);
    BtnCanc.Caption := 'Cancelar';
    BtnCanc.ModalResult := mrCancel;
    BtnCanc.Cancel := True;

    AplicarTemaEmDialogo(Dlg);
    if Dlg.ShowModal <> mrOk then Exit;

    Escala := EnsureRange(CboEsc.ItemIndex + 1, 1, 4);
    if ComoPNG then
    begin
      case CboFundo.ItemIndex of
        0: begin FundoTransp := True; FundoBranco := False; TemaEsc := False; end;
        1: begin FundoTransp := False; FundoBranco := True; TemaEsc := False; end;
        2: begin FundoTransp := False; FundoBranco := False; TemaEsc := False; end;
      else
        begin FundoTransp := False; FundoBranco := False; TemaEsc := True; end;
      end;
    end
    else
    begin
      case CboFundo.ItemIndex of
        0: begin FundoBranco := True; TemaEsc := False; end;
        1: begin FundoBranco := False; TemaEsc := False; end;
      else
        begin FundoBranco := False; TemaEsc := True; end;
      end;
    end;
  finally
    Dlg.Free;
  end;

  SD := TSaveDialog.Create(Self);
  try
    if ComoPNG then
    begin
      SD.Title := 'Exportar Quadro Branco (PNG)';
      SD.Filter := 'Imagem PNG (*.png)|*.png';
      SD.DefaultExt := 'png';
      SD.FileName := QBNomeBaseSugerido + '.png';
    end
    else
    begin
      SD.Title := 'Exportar Quadro Branco (JPG)';
      SD.Filter := 'Imagem JPG (*.jpg;*.jpeg)|*.jpg;*.jpeg';
      SD.DefaultExt := 'jpg';
      SD.FileName := QBNomeBaseSugerido + '.jpg';
    end;
    SD.Options := SD.Options + [ofOverwritePrompt];
    if SD.Execute then
    begin
      try
        if ComoPNG then
          ExportarQuadroLivrePNG(FCasoQuadroBrancoIndep, SD.FileName, Escala, TemaEsc, FundoTransp, FundoBranco)
        else
          ExportarQuadroLivreJPG(FCasoQuadroBrancoIndep, SD.FileName, Escala, TemaEsc, FundoBranco);
      except
        on E: Exception do
          MessageDlg('Erro ao exportar imagem', E.Message, mtError, [mbOK], 0);
      end;
    end;
  finally
    SD.Free;
  end;
end;

procedure TFormPrincipal.QBExportarPDFClick(Sender: TObject);
var
  SD: TSaveDialog;
  TemaEsc: Boolean;
begin
  if (FCasoQuadroBrancoIndep = nil) or (FCasoQuadroBrancoIndep.QuadroLivre.Count = 0) then
  begin
    MessageDlg('Quadro Branco vazio', 'Adicione ao menos um elemento no Quadro Branco antes de exportar.', mtInformation, [mbOK], 0);
    Exit;
  end;
  TemaEsc := (FCanvasQuadroBrancoIndep <> nil) and FCanvasQuadroBrancoIndep.TemaEscuro;
  SD := TSaveDialog.Create(Self);
  try
    SD.Title := 'Exportar Quadro Branco (PDF)';
    SD.Filter := 'Documento PDF (*.pdf)|*.pdf';
    SD.DefaultExt := 'pdf';
    SD.Options := SD.Options + [ofOverwritePrompt];
    SD.FileName := QBNomeBaseSugerido + '.pdf';
    if SD.Execute then
    begin
      try
        ExportarQuadroLivrePDF(FCasoQuadroBrancoIndep, SD.FileName, TemaEsc, QBNomeBaseSugerido);
      except
        on E: Exception do
          MessageDlg('Erro ao exportar PDF', E.Message, mtError, [mbOK], 0);
      end;
    end;
  finally
    SD.Free;
  end;
end;

procedure TFormPrincipal.AtualizarEstadoUIQuadroBranco;
var
  El, ElItem: TElementoQuadroLivre;
  I, Qtd, QtdSel, EspAtiva, OpacAtiva, RaioAtivo, BrilhoAtivo, ContrasteAtivo: Integer;
  HexBordaAtiva, HexFundoAtiva, TxtCont, NomeArq, TxtCantos: string;
  EstiloAtivo: TEstiloConectorQL;
  MostrarProps, MostrarFundo, MostrarConector, MostrarTexto, MostrarImagem: Boolean;
  ImgEspH, ImgEspV, EmCrop, TemCrop, PodeRecortar, MostrarControlesNormaisImg: Boolean;
begin
  if (FTabQuadroBranco = nil) or (FCanvasQuadroBrancoIndep = nil) then Exit;

  if FCasoQuadroBrancoIndep <> nil then
    Qtd := FCasoQuadroBrancoIndep.QuadroLivre.Count
  else
    Qtd := 0;

  QtdSel := FCanvasQuadroBrancoIndep.QuantidadeSelecionados;

  if FLblQBContagem <> nil then
  begin
    if Trim(FCaminhoQuadroBranco) <> '' then
      NomeArq := ExtractFileName(FCaminhoQuadroBranco)
    else if Trim(FTituloQuadroBranco) <> '' then
      NomeArq := Trim(FTituloQuadroBranco)
    else
      NomeArq := '';

    if Qtd = 1 then
      TxtCont := '1 elemento'
    else
      TxtCont := Format('%d elementos', [Qtd]);
    if QtdSel > 1 then
      TxtCont := TxtCont + Format(' • %d selecionados', [QtdSel]);
    if NomeArq <> '' then
    begin
      if FModificadoQuadroBranco then
        TxtCont := '* ' + NomeArq + ' • ' + TxtCont
      else
        TxtCont := NomeArq + ' • ' + TxtCont;
    end;
    FLblQBContagem.Caption := TxtCont;
  end;

  if FBtnQBDesfazer <> nil then
    FBtnQBDesfazer.Enabled := (FUndoQuadroBranco <> nil) and (FUndoQuadroBranco.Count > 0);
  if FBtnQBRefazer <> nil then
    FBtnQBRefazer.Enabled := (FRedoQuadroBranco <> nil) and (FRedoQuadroBranco.Count > 0);

  for I := 0 to High(FBtnsQBFerramenta) do
    if FBtnsQBFerramenta[I] <> nil then
      FBtnsQBFerramenta[I].Ativo := (FBtnsQBFerramenta[I].Ferramenta = FCanvasQuadroBrancoIndep.Ferramenta);

  El := FCanvasQuadroBrancoIndep.ElementoSelecionado;

  MostrarProps := (QtdSel > 0) or
    (FCanvasQuadroBrancoIndep.Ferramenta in [fqlPostIt, fqlRetangulo, fqlElipse, fqlTexto, fqlSeta, fqlTracoLivre]);
  if FPnlQBProps <> nil then
    FPnlQBProps.Visible := MostrarProps;

  OpacAtiva := 100;
  RaioAtivo := 0;
  BrilhoAtivo := 0;
  ContrasteAtivo := 0;
  MostrarImagem := False;
  ImgEspH := False;
  ImgEspV := False;
  EmCrop := FCanvasQuadroBrancoIndep.EmModoCrop;
  TemCrop := False;
  PodeRecortar := False;

  if (QtdSel > 0) and (El <> nil) then
  begin
    HexBordaAtiva := NormalizarHexCorQL(El.CorBordaHex);
    HexFundoAtiva := NormalizarHexCorQL(El.CorFundoHex);
    EspAtiva := El.Espessura;
    EstiloAtivo := El.EstiloConector;
    MostrarFundo := False;
    MostrarConector := False;
    if FCasoQuadroBrancoIndep <> nil then
      for I := 0 to FCasoQuadroBrancoIndep.QuadroLivre.Count - 1 do
      begin
        ElItem := FCasoQuadroBrancoIndep.QuadroLivre[I];
        if not FCanvasQuadroBrancoIndep.ElementoEstaSelecionado(ElItem.Id) then Continue;
        if ElItem.Tipo in [teqPostIt, teqRetangulo, teqElipse, teqTexto] then
          MostrarFundo := True;
        if ElItem.Tipo = teqSeta then
          MostrarConector := True;
        if ElItem.Tipo = teqImagem then
        begin
          MostrarImagem := True;
          if (ElItem.CropEsq > 0.0001) or (ElItem.CropTopo > 0.0001) or
             (ElItem.CropDir > 0.0001) or (ElItem.CropBase > 0.0001) then
            TemCrop := True;
        end;
      end;
    if El.Tipo = teqImagem then
    begin
      OpacAtiva := EnsureRange(El.Opacidade, 0, 100);
      ImgEspH := El.EspelharH;
      ImgEspV := El.EspelharV;
      RaioAtivo := EnsureRange(El.RaioCanto, 0, 50);
      BrilhoAtivo := EnsureRange(El.Brilho, -100, 100);
      ContrasteAtivo := EnsureRange(El.Contraste, -100, 100);
      PodeRecortar := (QtdSel = 1) and (El.ImagemBase64 <> '');
    end;
    MostrarTexto := (QtdSel = 1) and (El.Tipo in [teqPostIt, teqRetangulo, teqElipse, teqSeta, teqTexto]);
  end
  else
  begin
    HexBordaAtiva := NormalizarHexCorQL(FCanvasQuadroBrancoIndep.CorBordaAtivaHex);
    if FCanvasQuadroBrancoIndep.Ferramenta = fqlPostIt then
    begin
      if FCanvasQuadroBrancoIndep.CorFundoAtivaHex <> '' then
        HexFundoAtiva := NormalizarHexCorQL(FCanvasQuadroBrancoIndep.CorFundoAtivaHex)
      else
        HexFundoAtiva := NormalizarHexCorQL(FCanvasQuadroBrancoIndep.CorPostItAtivaHex);
    end
    else
      HexFundoAtiva := NormalizarHexCorQL(FCanvasQuadroBrancoIndep.CorFundoAtivaHex);
    EspAtiva := FCanvasQuadroBrancoIndep.EspessuraAtiva;
    EstiloAtivo := FCanvasQuadroBrancoIndep.EstiloConectorAtivo;
    MostrarFundo := FCanvasQuadroBrancoIndep.Ferramenta in [fqlPostIt, fqlRetangulo, fqlElipse, fqlTexto];
    MostrarConector := FCanvasQuadroBrancoIndep.Ferramenta = fqlSeta;
    MostrarTexto := False;
  end;

  for I := 0 to High(FBtnsQBBordaCor) do
    if FBtnsQBBordaCor[I] <> nil then
      FBtnsQBBordaCor[I].Selecionado := SameText(FBtnsQBBordaCor[I].CorHex, HexBordaAtiva);

  for I := 0 to High(FBtnsQBFundoCor) do
    if FBtnsQBFundoCor[I] <> nil then
      FBtnsQBFundoCor[I].Selecionado := SameText(FBtnsQBFundoCor[I].CorHex, HexFundoAtiva);

  for I := 0 to High(FBtnsQBEsp) do
    if FBtnsQBEsp[I] <> nil then
      FBtnsQBEsp[I].Ativo := (FBtnsQBEsp[I].Tag = EspAtiva);

  if FPnlQBGrupoFundo <> nil then FPnlQBGrupoFundo.Visible := MostrarFundo;
  if FPnlQBGrupoConector <> nil then FPnlQBGrupoConector.Visible := MostrarConector;
  if FPnlQBGrupoImagem <> nil then FPnlQBGrupoImagem.Visible := MostrarImagem or EmCrop;
  if FPnlQBGrupoAcoes <> nil then FPnlQBGrupoAcoes.Visible := (QtdSel > 0);
  if FBtnQBTexto <> nil then FBtnQBTexto.Enabled := MostrarTexto;

  MostrarControlesNormaisImg := MostrarImagem and (not EmCrop);
  if FBtnQBRecortar <> nil then
  begin
    if EmCrop then
    begin
      FBtnQBRecortar.Caption := '✓ Concluir';
      FBtnQBRecortar.Ativo := True;
      FBtnQBRecortar.Enabled := True;
    end
    else
    begin
      FBtnQBRecortar.Caption := '✂ Recortar';
      FBtnQBRecortar.Ativo := False;
      FBtnQBRecortar.Enabled := PodeRecortar;
    end;
  end;
  if FBtnQBRestaurarCrop <> nil then
    FBtnQBRestaurarCrop.Enabled := EmCrop or TemCrop;
  if FBtnQBCancelarCrop <> nil then
    FBtnQBCancelarCrop.Visible := EmCrop;
  if FLblQBCropDica <> nil then
    FLblQBCropDica.Visible := EmCrop;

  if FBtnQBGirarEsq <> nil then FBtnQBGirarEsq.Visible := MostrarControlesNormaisImg;
  if FBtnQBGirarDir <> nil then FBtnQBGirarDir.Visible := MostrarControlesNormaisImg;
  if FBtnQBEspelharH <> nil then
  begin
    FBtnQBEspelharH.Visible := MostrarControlesNormaisImg;
    FBtnQBEspelharH.Ativo := ImgEspH;
  end;
  if FBtnQBEspelharV <> nil then
  begin
    FBtnQBEspelharV.Visible := MostrarControlesNormaisImg;
    FBtnQBEspelharV.Ativo := ImgEspV;
  end;
  if FLblQBOpacidade <> nil then FLblQBOpacidade.Visible := MostrarControlesNormaisImg;
  for I := 0 to High(FBtnsQBOpacidade) do
    if FBtnsQBOpacidade[I] <> nil then
    begin
      FBtnsQBOpacidade[I].Visible := MostrarControlesNormaisImg;
      FBtnsQBOpacidade[I].Ativo := MostrarControlesNormaisImg and (FBtnsQBOpacidade[I].Tag = OpacAtiva);
    end;

  if FLblQBCantos <> nil then FLblQBCantos.Visible := MostrarControlesNormaisImg;
  if FBtnQBCantos <> nil then
  begin
    FBtnQBCantos.Visible := MostrarControlesNormaisImg;
    if RaioAtivo >= 50 then
      TxtCantos := 'Circular ▾'
    else if RaioAtivo >= 15 then
      TxtCantos := 'Arred. ▾'
    else if RaioAtivo > 0 then
      TxtCantos := 'Suave ▾'
    else
      TxtCantos := 'Reto ▾';
    FBtnQBCantos.Caption := TxtCantos;
    FBtnQBCantos.Ativo := RaioAtivo > 0;
  end;
  if FPopQBCantos <> nil then
  begin
    for I := 0 to FPopQBCantos.Items.Count - 1 do
      FPopQBCantos.Items[I].Checked := (FPopQBCantos.Items[I].Tag = RaioAtivo);
  end;

  if FLblQBBrilho <> nil then FLblQBBrilho.Visible := MostrarControlesNormaisImg;
  if FBtnQBBrilhoMenos <> nil then FBtnQBBrilhoMenos.Visible := MostrarControlesNormaisImg;
  if FLblQBBrilhoVal <> nil then
  begin
    FLblQBBrilhoVal.Visible := MostrarControlesNormaisImg;
    if BrilhoAtivo > 0 then
      FLblQBBrilhoVal.Caption := '+' + IntToStr(BrilhoAtivo)
    else
      FLblQBBrilhoVal.Caption := IntToStr(BrilhoAtivo);
  end;
  if FBtnQBBrilhoMais <> nil then FBtnQBBrilhoMais.Visible := MostrarControlesNormaisImg;

  if FLblQBContraste <> nil then FLblQBContraste.Visible := MostrarControlesNormaisImg;
  if FBtnQBContrasteMenos <> nil then FBtnQBContrasteMenos.Visible := MostrarControlesNormaisImg;
  if FLblQBContrasteVal <> nil then
  begin
    FLblQBContrasteVal.Visible := MostrarControlesNormaisImg;
    if ContrasteAtivo > 0 then
      FLblQBContrasteVal.Caption := '+' + IntToStr(ContrasteAtivo)
    else
      FLblQBContrasteVal.Caption := IntToStr(ContrasteAtivo);
  end;
  if FBtnQBContrasteMais <> nil then FBtnQBContrasteMais.Visible := MostrarControlesNormaisImg;
  if FBtnQBZerarAjustes <> nil then
  begin
    FBtnQBZerarAjustes.Visible := MostrarControlesNormaisImg;
    FBtnQBZerarAjustes.Enabled := (BrilhoAtivo <> 0) or (ContrasteAtivo <> 0);
  end;

  if FBtnQBConReto <> nil then FBtnQBConReto.Ativo := (EstiloAtivo = ecqReto);
  if FBtnQBConOrtogonal <> nil then FBtnQBConOrtogonal.Ativo := (EstiloAtivo = ecqOrtogonal);

  if FBtnQBGrade <> nil then FBtnQBGrade.Ativo := FCanvasQuadroBrancoIndep.MostrarGrade;
  if FBtnQBSnap <> nil then FBtnQBSnap.Ativo := FCanvasQuadroBrancoIndep.SnapGrade;
  if FBtnQBZoomPct <> nil then
    FBtnQBZoomPct.Caption := Format('%d%%', [Round(FCanvasQuadroBrancoIndep.Zoom * 100)]);
end;

function TFormPrincipal.QBCapturarSnapshot: string;
begin
  Result := '';
  if FCasoQuadroBrancoIndep <> nil then
    Result := CasoParaJSONCompacto(FCasoQuadroBrancoIndep);
end;

procedure TFormPrincipal.QBRegistrarUndo(const SnapAnterior: string);
begin
  if (SnapAnterior = '') or (FUndoQuadroBranco = nil) or (FRedoQuadroBranco = nil) then Exit;
  FUndoQuadroBranco.Add(SnapAnterior);
  while FUndoQuadroBranco.Count > QB_MAX_UNDO do
    FUndoQuadroBranco.Delete(0);
  FRedoQuadroBranco.Clear;
  AtualizarEstadoUIQuadroBranco;
end;

procedure TFormPrincipal.QBExecutarUndo;
var
  SnapAtual, SnapAnt, SelIdAnt: string;
begin
  if (FCasoQuadroBrancoIndep = nil) or (FUndoQuadroBranco = nil) or (FUndoQuadroBranco.Count = 0) then Exit;
  SelIdAnt := FCanvasQuadroBrancoIndep.ElementoSelecionadoId;
  SnapAtual := QBCapturarSnapshot;
  SnapAnt := FUndoQuadroBranco[FUndoQuadroBranco.Count - 1];
  FUndoQuadroBranco.Delete(FUndoQuadroBranco.Count - 1);
  if SnapAtual <> '' then
    FRedoQuadroBranco.Add(SnapAtual);
  SubstituirConteudoCasoPorJSON(FCasoQuadroBrancoIndep, SnapAnt);
  AtualizarConectoresVinculadosQL(FCasoQuadroBrancoIndep);
  if (SelIdAnt <> '') and (FCasoQuadroBrancoIndep.BuscarElementoQuadroLivrePorId(SelIdAnt) <> nil) then
    FCanvasQuadroBrancoIndep.SelecionarPorId(SelIdAnt)
  else
    FCanvasQuadroBrancoIndep.LimparSelecaoEInteracao;
  MarcarModificadoQuadroBranco(True);
  AtualizarEstadoUIQuadroBranco;
end;

procedure TFormPrincipal.QBExecutarRedo;
var
  SnapAtual, SnapProx, SelIdAnt: string;
begin
  if (FCasoQuadroBrancoIndep = nil) or (FRedoQuadroBranco = nil) or (FRedoQuadroBranco.Count = 0) then Exit;
  SelIdAnt := FCanvasQuadroBrancoIndep.ElementoSelecionadoId;
  SnapAtual := QBCapturarSnapshot;
  SnapProx := FRedoQuadroBranco[FRedoQuadroBranco.Count - 1];
  FRedoQuadroBranco.Delete(FRedoQuadroBranco.Count - 1);
  if SnapAtual <> '' then
    FUndoQuadroBranco.Add(SnapAtual);
  SubstituirConteudoCasoPorJSON(FCasoQuadroBrancoIndep, SnapProx);
  AtualizarConectoresVinculadosQL(FCasoQuadroBrancoIndep);
  if (SelIdAnt <> '') and (FCasoQuadroBrancoIndep.BuscarElementoQuadroLivrePorId(SelIdAnt) <> nil) then
    FCanvasQuadroBrancoIndep.SelecionarPorId(SelIdAnt)
  else
    FCanvasQuadroBrancoIndep.LimparSelecaoEInteracao;
  MarcarModificadoQuadroBranco(True);
  AtualizarEstadoUIQuadroBranco;
end;

procedure TFormPrincipal.QBCanvasAlterado(Sender: TObject);
begin
  MarcarModificadoQuadroBranco(True);
  AtualizarEstadoUIQuadroBranco;
end;

procedure TFormPrincipal.QBCanvasSelecaoAlterada(Sender: TObject);
begin
  AtualizarEstadoUIQuadroBranco;
end;

procedure TFormPrincipal.QBCanvasFerramentaAlterada(Sender: TObject);
begin
  AtualizarEstadoUIQuadroBranco;
end;

procedure TFormPrincipal.QBCanvasZoomAlterado(Sender: TObject);
begin
  if (FBtnQBZoomPct <> nil) and (FCanvasQuadroBrancoIndep <> nil) then
    FBtnQBZoomPct.Caption := Format('%d%%', [Round(FCanvasQuadroBrancoIndep.Zoom * 100)]);
end;

procedure TFormPrincipal.QBCanvasEditarTexto(Sender: TObject; El: TElementoQuadroLivre; Novo: Boolean);
var
  Dlg: TForm;
  PnlSimb, PnlRod: TPanel;
  Memo: TMemo;
  BtnOk, BtnCanc: TButton;
  Helper: TDlgEditarLinhaHelper;
  Snap, TextoAntes: string;
  Simbs: array[0..8] of string;
  B: TSpeedButton;
  I, XCur: Integer;
begin
  if El = nil then Exit;
  TextoAntes := El.Texto;
  Snap := QBCapturarSnapshot;

  Dlg := TForm.CreateNew(Self);
  Helper := TDlgEditarLinhaHelper.Create;
  try
    Dlg.Caption := 'Editar texto — ' + NomeTipoElementoQuadroLivreAmigavel(El.Tipo);
    Dlg.Position := poScreenCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.ClientWidth := 460;
    Dlg.ClientHeight := 250;

    PnlSimb := TPanel.Create(Dlg);
    PnlSimb.Parent := Dlg;
    PnlSimb.Align := alTop;
    PnlSimb.Height := 34;
    PnlSimb.BevelOuter := bvNone;

    Simbs[0] := '→'; Simbs[1] := '←'; Simbs[2] := '↔';
    Simbs[3] := 'Sᴰ'; Simbs[4] := 'S^Δ'; Simbs[5] := 'R⁺';
    Simbs[6] := 'R⁻'; Simbs[7] := 'P⁺'; Simbs[8] := 'P⁻';

    Memo := TMemo.Create(Dlg);
    Memo.Parent := Dlg;
    Memo.Align := alClient;
    Memo.BorderSpacing.Around := 10;
    Memo.ScrollBars := ssAutoVertical;
    Memo.WordWrap := True;
    Memo.Text := El.Texto;

    Helper.Dlg := Dlg;
    Helper.AlvoPadrao := Memo;
    Helper.UltimoEditFocado := Memo;

    XCur := 10;
    for I := 0 to High(Simbs) do
    begin
      B := TSpeedButton.Create(Dlg);
      B.Parent := PnlSimb;
      B.SetBounds(XCur, 5, 34, 24);
      B.Caption := Simbs[I];
      B.OnClick := @Helper.SimboloDlgClick;
      Inc(XCur, 38);
    end;

    PnlRod := TPanel.Create(Dlg);
    PnlRod.Parent := Dlg;
    PnlRod.Align := alBottom;
    PnlRod.Height := 44;
    PnlRod.BevelOuter := bvNone;

    BtnOk := TButton.Create(Dlg);
    BtnOk.Parent := PnlRod;
    BtnOk.SetBounds(274, 8, 84, 28);
    BtnOk.Caption := 'Aplicar';
    BtnOk.ModalResult := mrOk;
    BtnOk.Default := False;

    BtnCanc := TButton.Create(Dlg);
    BtnCanc.Parent := PnlRod;
    BtnCanc.SetBounds(364, 8, 84, 28);
    BtnCanc.Caption := 'Cancelar';
    BtnCanc.ModalResult := mrCancel;
    BtnCanc.Cancel := True;

    AplicarTemaEmDialogo(Dlg);
    Dlg.ActiveControl := Memo;
    Memo.SelectAll;

    if Dlg.ShowModal = mrOk then
    begin
      if Memo.Text <> TextoAntes then
      begin
        El.Texto := Memo.Text;
        if not Novo then
          QBRegistrarUndo(Snap);
        MarcarModificadoQuadroBranco(True);
        FCanvasQuadroBrancoIndep.Invalidate;
        if FCanvasQuadroBrancoIndep.HandleAllocated then
          FCanvasQuadroBrancoIndep.Update;
        AtualizarEstadoUIQuadroBranco;
      end;
    end;
  finally
    Helper.Free;
    Dlg.Free;
  end;
end;

procedure TFormPrincipal.QBFormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (FCanvasQuadroBrancoIndep = nil) or (FTabQuadroBranco = nil) then Exit;
  if ActiveControl is TCustomEdit then Exit;

  if FCanvasQuadroBrancoIndep.EmModoCrop then
  begin
    if Key = VK_RETURN then
    begin
      FCanvasQuadroBrancoIndep.ConfirmarModoCrop;
      Key := 0;
    end
    else if Key = VK_ESCAPE then
    begin
      FCanvasQuadroBrancoIndep.CancelarModoCrop;
      Key := 0;
    end;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('Z')) then
  begin
    if ssShift in Shift then
      QBExecutarRedo
    else
      QBExecutarUndo;
    Key := 0;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('Y')) then
  begin
    QBExecutarRedo;
    Key := 0;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('N')) then
  begin
    QBNovoClick(nil);
    Key := 0;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('O')) then
  begin
    QBAbrirClick(nil);
    Key := 0;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('S')) then
  begin
    QBExecutarSalvar(ssShift in Shift);
    Key := 0;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('A')) then
  begin
    FCanvasQuadroBrancoIndep.SelecionarTodos;
    Key := 0;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('C')) then
  begin
    if FCanvasQuadroBrancoIndep.CopiarSelecao then
      Key := 0;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('V')) then
  begin
    if FCanvasQuadroBrancoIndep.ColarClipboard then
      Key := 0;
    Exit;
  end;

  if (ssCtrl in Shift) and (Key = Ord('D')) then
  begin
    if FCanvasQuadroBrancoIndep.DuplicarSelecao then
      Key := 0;
    Exit;
  end;

  if Shift = [] then
  begin
    case Key of
      Ord('1'), Ord('V'): begin FCanvasQuadroBrancoIndep.Ferramenta := fqlSelecionar; Key := 0; end;
      Ord('2'), Ord('N'): begin FCanvasQuadroBrancoIndep.Ferramenta := fqlPostIt; Key := 0; end;
      Ord('3'), Ord('R'): begin FCanvasQuadroBrancoIndep.Ferramenta := fqlRetangulo; Key := 0; end;
      Ord('4'), Ord('O'): begin FCanvasQuadroBrancoIndep.Ferramenta := fqlElipse; Key := 0; end;
      Ord('5'), Ord('T'): begin FCanvasQuadroBrancoIndep.Ferramenta := fqlTexto; Key := 0; end;
      Ord('6'), Ord('A'): begin FCanvasQuadroBrancoIndep.Ferramenta := fqlSeta; Key := 0; end;
      Ord('7'), Ord('P'): begin FCanvasQuadroBrancoIndep.Ferramenta := fqlTracoLivre; Key := 0; end;
      Ord('8'), Ord('E'): begin FCanvasQuadroBrancoIndep.Ferramenta := fqlBorracha; Key := 0; end;
      Ord('I'): begin QBInserirImagemClick(nil); Key := 0; end;
      Ord('0'): begin FCanvasQuadroBrancoIndep.AjustarTela; Key := 0; end;
      VK_ADD, VK_OEM_PLUS: begin FCanvasQuadroBrancoIndep.ZoomIn; Key := 0; end;
      VK_SUBTRACT, VK_OEM_MINUS: begin FCanvasQuadroBrancoIndep.ZoomOut; Key := 0; end;
      VK_DELETE, VK_BACK:
        if FCanvasQuadroBrancoIndep.RemoverSelecao then Key := 0;
      VK_ESCAPE:
        begin
          if FCanvasQuadroBrancoIndep.Ferramenta <> fqlSelecionar then
            FCanvasQuadroBrancoIndep.Ferramenta := fqlSelecionar
          else
            FCanvasQuadroBrancoIndep.LimparSelecaoEInteracao;
          Key := 0;
        end;
      VK_RETURN, VK_F2:
        begin
          if (FCanvasQuadroBrancoIndep.QuantidadeSelecionados = 1) and
             (FCanvasQuadroBrancoIndep.ElementoSelecionado <> nil) and
             (FCanvasQuadroBrancoIndep.ElementoSelecionado.Tipo in [teqPostIt, teqRetangulo, teqElipse, teqSeta, teqTexto]) then
          begin
            QBCanvasEditarTexto(FCanvasQuadroBrancoIndep, FCanvasQuadroBrancoIndep.ElementoSelecionado, False);
            Key := 0;
          end;
        end;
    end;
  end;
end;

procedure TFormPrincipal.QBFerramentaBtnClick(Sender: TObject);
begin
  if (FCanvasQuadroBrancoIndep = nil) or (not (Sender is TBotaoFerramentaQB)) then Exit;
  FCanvasQuadroBrancoIndep.Ferramenta := TBotaoFerramentaQB(Sender).Ferramenta;
  if FCanvasQuadroBrancoIndep.CanFocus then
    FCanvasQuadroBrancoIndep.SetFocus;
end;

procedure TFormPrincipal.QBBordaSwatchClick(Sender: TObject);
begin
  if (FCanvasQuadroBrancoIndep = nil) or (not (Sender is TBotaoCorSwatchQB)) then Exit;
  FCanvasQuadroBrancoIndep.AplicarCorBordaSelecao(TBotaoCorSwatchQB(Sender).CorHex);
end;

procedure TFormPrincipal.QBBordaCustomClick(Sender: TObject);
var
  CD: TColorDialog;
  HexAtual: string;
begin
  if FCanvasQuadroBrancoIndep = nil then Exit;
  CD := TColorDialog.Create(Self);
  try
    if FCanvasQuadroBrancoIndep.ElementoSelecionado <> nil then
      HexAtual := FCanvasQuadroBrancoIndep.ElementoSelecionado.CorBordaHex
    else
      HexAtual := FCanvasQuadroBrancoIndep.CorBordaAtivaHex;
    if HexAtual <> '' then
      CD.Color := HexParaCor(HexAtual, clBlack);
    if CD.Execute then
      FCanvasQuadroBrancoIndep.AplicarCorBordaSelecao(CorParaHex(CD.Color));
  finally
    CD.Free;
  end;
end;

procedure TFormPrincipal.QBFundoSwatchClick(Sender: TObject);
begin
  if (FCanvasQuadroBrancoIndep = nil) or (not (Sender is TBotaoCorSwatchQB)) then Exit;
  FCanvasQuadroBrancoIndep.AplicarCorFundoSelecao(TBotaoCorSwatchQB(Sender).CorHex);
end;

procedure TFormPrincipal.QBFundoCustomClick(Sender: TObject);
var
  CD: TColorDialog;
  HexAtual: string;
begin
  if FCanvasQuadroBrancoIndep = nil then Exit;
  CD := TColorDialog.Create(Self);
  try
    if FCanvasQuadroBrancoIndep.ElementoSelecionado <> nil then
      HexAtual := FCanvasQuadroBrancoIndep.ElementoSelecionado.CorFundoHex
    else
      HexAtual := FCanvasQuadroBrancoIndep.CorFundoAtivaHex;
    if HexAtual <> '' then
      CD.Color := HexParaCor(HexAtual, clYellow);
    if CD.Execute then
      FCanvasQuadroBrancoIndep.AplicarCorFundoSelecao(CorParaHex(CD.Color));
  finally
    CD.Free;
  end;
end;

procedure TFormPrincipal.QBEspessuraBtnClick(Sender: TObject);
begin
  if (FCanvasQuadroBrancoIndep = nil) or (not (Sender is TBotaoPlano)) then Exit;
  FCanvasQuadroBrancoIndep.AplicarEspessuraSelecao(TBotaoPlano(Sender).Tag);
end;

procedure TFormPrincipal.QBConectorEstiloClick(Sender: TObject);
begin
  if (FCanvasQuadroBrancoIndep = nil) or (not (Sender is TBotaoPlano)) then Exit;
  FCanvasQuadroBrancoIndep.AplicarEstiloConectorSelecao(TEstiloConectorQL(TBotaoPlano(Sender).Tag));
end;

procedure TFormPrincipal.QBDesfazerClick(Sender: TObject);
begin
  QBExecutarUndo;
end;

procedure TFormPrincipal.QBRefazerClick(Sender: TObject);
begin
  QBExecutarRedo;
end;

procedure TFormPrincipal.QBTextoClick(Sender: TObject);
var
  El: TElementoQuadroLivre;
begin
  if FCanvasQuadroBrancoIndep = nil then Exit;
  El := FCanvasQuadroBrancoIndep.ElementoSelecionado;
  if (El <> nil) and (El.Tipo in [teqPostIt, teqRetangulo, teqElipse, teqSeta, teqTexto]) then
    QBCanvasEditarTexto(FCanvasQuadroBrancoIndep, El, False);
end;

procedure TFormPrincipal.QBDuplicarClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.DuplicarSelecao;
end;

procedure TFormPrincipal.QBFrenteClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.TrazerSelecaoParaFrente;
end;

procedure TFormPrincipal.QBTrasClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.EnviarSelecaoParaTras;
end;

procedure TFormPrincipal.QBExcluirClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.RemoverSelecao;
end;

procedure TFormPrincipal.QBGradeClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep = nil then Exit;
  FCanvasQuadroBrancoIndep.MostrarGrade := not FCanvasQuadroBrancoIndep.MostrarGrade;
  AtualizarEstadoUIQuadroBranco;
end;

procedure TFormPrincipal.QBSnapClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep = nil then Exit;
  FCanvasQuadroBrancoIndep.SnapGrade := not FCanvasQuadroBrancoIndep.SnapGrade;
  AtualizarEstadoUIQuadroBranco;
end;

procedure TFormPrincipal.QBZoomOutClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.ZoomOut;
end;

procedure TFormPrincipal.QBZoomPctClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.ResetZoom;
end;

procedure TFormPrincipal.QBZoomInClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.ZoomIn;
end;

procedure TFormPrincipal.QBAjustarClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.AjustarTela;
end;

procedure TFormPrincipal.QBInserirImagemClick(Sender: TObject);
var
  OD: TOpenDialog;
begin
  if (FCanvasQuadroBrancoIndep = nil) or (FCasoQuadroBrancoIndep = nil) then Exit;
  OD := TOpenDialog.Create(Self);
  try
    OD.Title := 'Inserir imagem no Quadro Branco';
    OD.Filter := 'Imagens (*.png;*.jpg;*.jpeg)|*.png;*.jpg;*.jpeg|PNG (*.png)|*.png|JPG (*.jpg;*.jpeg)|*.jpg;*.jpeg';
    if OD.Execute then
    begin
      try
        FCanvasQuadroBrancoIndep.InserirImagemDeArquivo(OD.FileName);
        if FCanvasQuadroBrancoIndep.CanFocus then
          FCanvasQuadroBrancoIndep.SetFocus;
      except
        on E: Exception do
          MessageDlg('Erro ao inserir imagem', E.Message, mtError, [mbOK], 0);
      end;
    end;
  finally
    OD.Free;
  end;
end;

procedure TFormPrincipal.QBGirarEsqClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.GirarSelecaoImagem(-90);
end;

procedure TFormPrincipal.QBGirarDirClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.GirarSelecaoImagem(90);
end;

procedure TFormPrincipal.QBEspelharHClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.EspelharSelecaoImagemH;
end;

procedure TFormPrincipal.QBEspelharVClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep <> nil then
    FCanvasQuadroBrancoIndep.EspelharSelecaoImagemV;
end;

procedure TFormPrincipal.QBOpacidadeBtnClick(Sender: TObject);
begin
  if (FCanvasQuadroBrancoIndep = nil) or (not (Sender is TBotaoPlano)) then Exit;
  FCanvasQuadroBrancoIndep.AplicarOpacidadeSelecaoImagem(TBotaoPlano(Sender).Tag);
end;

procedure TFormPrincipal.QBRecortarClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep = nil then Exit;
  if FCanvasQuadroBrancoIndep.EmModoCrop then
    FCanvasQuadroBrancoIndep.ConfirmarModoCrop
  else
    FCanvasQuadroBrancoIndep.IniciarModoCrop;
  if FCanvasQuadroBrancoIndep.CanFocus then
    FCanvasQuadroBrancoIndep.SetFocus;
end;

procedure TFormPrincipal.QBRestaurarCropClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep = nil then Exit;
  FCanvasQuadroBrancoIndep.RestaurarCropSelecaoImagem;
end;

procedure TFormPrincipal.QBCancelarCropClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep = nil then Exit;
  FCanvasQuadroBrancoIndep.CancelarModoCrop;
end;

procedure TFormPrincipal.QBCantosBtnClick(Sender: TObject);
var
  Pt: TPoint;
begin
  if (FBtnQBCantos = nil) or (FPopQBCantos = nil) then Exit;
  Pt := FBtnQBCantos.ClientToScreen(Point(0, FBtnQBCantos.Height));
  FPopQBCantos.Popup(Pt.X, Pt.Y);
end;

procedure TFormPrincipal.QBCantosMenuItemClick(Sender: TObject);
begin
  if (FCanvasQuadroBrancoIndep = nil) or (not (Sender is TMenuItem)) then Exit;
  FCanvasQuadroBrancoIndep.AplicarRaioCantoSelecaoImagem(TMenuItem(Sender).Tag);
end;

procedure TFormPrincipal.QBBrilhoAjustarClick(Sender: TObject);
var
  El: TElementoQuadroLivre;
  NovoBril: Integer;
begin
  if (FCanvasQuadroBrancoIndep = nil) or (not (Sender is TBotaoPlano)) then Exit;
  El := FCanvasQuadroBrancoIndep.ElementoSelecionado;
  if (El = nil) or (El.Tipo <> teqImagem) then Exit;
  NovoBril := EnsureRange(El.Brilho + TBotaoPlano(Sender).Tag, -100, 100);
  FCanvasQuadroBrancoIndep.AplicarBrilhoContrasteSelecaoImagem(NovoBril, El.Contraste);
end;

procedure TFormPrincipal.QBContrasteAjustarClick(Sender: TObject);
var
  El: TElementoQuadroLivre;
  NovoContr: Integer;
begin
  if (FCanvasQuadroBrancoIndep = nil) or (not (Sender is TBotaoPlano)) then Exit;
  El := FCanvasQuadroBrancoIndep.ElementoSelecionado;
  if (El = nil) or (El.Tipo <> teqImagem) then Exit;
  NovoContr := EnsureRange(El.Contraste + TBotaoPlano(Sender).Tag, -100, 100);
  FCanvasQuadroBrancoIndep.AplicarBrilhoContrasteSelecaoImagem(El.Brilho, NovoContr);
end;

procedure TFormPrincipal.QBZerarAjustesClick(Sender: TObject);
begin
  if FCanvasQuadroBrancoIndep = nil then Exit;
  FCanvasQuadroBrancoIndep.AplicarBrilhoContrasteSelecaoImagem(0, 0);
end;

initialization
  {$I assets/bfa_icon.lrs}

end.
