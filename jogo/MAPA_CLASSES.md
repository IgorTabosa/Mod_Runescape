# Mapa de classes do jogo (para os módulos do mod)

Fonte: dump do UE4SS v4.0.0 no servidor Windows (buildid 27267061) rodando sob Wine, 16/12/2026.
O dump completo fica em `jogo/dump/` (fora do git, é conteúdo do jogo). Aqui só anotamos nomes e campos.
Módulo de C++ do jogo: `Dominion` (`/Script/Dominion`).

## 4.1 / 4.2 Tempo (dia, noite, amanhecer, entardecer)
- `AInGameTimeActor` (um por mundo):
  - `int32 RealTimeMinutesPerInGameDay` — minutos reais por dia de jogo (ciclo inteiro).
  - `float TimeOfDawn`, `float TimeOfDusk` — hora do amanhecer e do entardecer (horas de jogo).
  - `FTimespan InitialTime`, `float StoredTime`, `float LastSyncTime`, `bool bIsTimePaused`.
- `UInGameTimeSubsystem` (`InGameTimeActor`, evento `DynamicDayOrNightChangedEvent`).
- `UInGameTimeFunctionLibrary`: `GetInGameTime`, `IsDaytime`, `IsNighttime`, `GetTimeOfDawn/Dusk`.
- Plano: durante o dia usar `RealTimeMinutesPerInGameDay = dia_min * 24 / (dusk - dawn)`; à noite `noite_min * 24 / (24 - (dusk - dawn))`.
  **A testar:** se trocar a taxa no meio do dia faz o relógio pular, e se os consoles recebem a nova taxa (risco: céu do console fora de sincronia).
- Amanhecer/entardecer: o jogo só tem os **horários** (`TimeOfDawn/Dusk`), não a duração da transição; a transição visual é do cliente. Dá para mudar quando começa/termina o dia, não a "duração" do crepúsculo.

## 4.3 Clima (chuva e raios)
- `EWeatherType`: Default, Sunny, Rain_Light, Rain_Heavy, Rain_Storm, Rain_LightningStorm, Fog, Cloudy, Velgar_BossFight, Sandstorm.
- `UWeatherSystemSetupDataAsset.Weights : TMap<EWeatherType, float>` — pesos do sorteio do clima. Ajustar pesos de chuva/tempestade = frequência.
- `UDynamicWeatherProfile`, `URegionalWeather`/`UDynamicRegionalWeather`, `ARegionSpecificGlobalWeatherActor` (tem `WeathersJSONData`).
- `UWeatherSubsystem.TrySetWeather(EWeatherType)`, `PauseWeather(bool)`; `UWeatherSettings.InGameTimeDurationOfForcedWeather`.

## 4.4–4.6 Estações e baús
- `ULinkedInventorySubsystem` é do **jogador local** (cliente): o baú "Linked" vanilla é resolvido no cliente. Para estações de processamento o servidor terá que **mover os itens ele mesmo**.
- `ULinkedInventoryComponent` (`bIsLinkable`, `bIsLocked`, `OwningBuildingActor`) — marca baús linkáveis/privados (respeitar `bIsLocked`).
- `UProcessingStationComponent`, `UProcessingStationInventoryComponent`, `UFuelInventoryComponent`, `UFuelItemData`.
- `UCraftingStationComponent` (bancadas de receita, `ValidRecipes`).
- `UInventoryComponent` / `UInventoryWithLogComponent` — inventário genérico (baús).

## 4.8 Portas
- `ASwitchableDoor : ASwitchableActor` (`OpenCloseDuration`, `BP_OnDoorStateChanged(EDoorState)`), `ASwitchBase.SetSwitchState(uint8)`.
- `UExclusiveDoorComponent`, `UExclusiveDoorSubsystem`. **A confirmar** qual classe é a porta construída pelo jogador.

## 4.11 Construção
- `UBuildingSettings` (`MaxNumPieces`, `PieceTagToMaxCountMap`) — limite de peças, não de estabilidade.
- `UBuildingStabilityComponent` sem campos expostos; estabilidade deve estar em `UBuildingPieceData` ou numa curva. **A procurar.**

## Situação do UE4SS no servidor
- O proxy `dwmapi.dll` do UE4SS **não carrega** no servidor headless (o executável não importa dwmapi).
- Solução: proxy próprio `version.dll` (`server/proxy-version/`), compilado com mingw-w64, que repassa as funções ao version.dll do sistema e carrega `ue4ss\UE4SS.dll`. Funcionou sob Wine 9.0.
- `DragonwildsQoL` carrega e lê o `config.json` no servidor.
