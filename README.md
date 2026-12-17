# 🎮 Jogo da Velha em Assembly RISC-V (RV32IM)

> Projeto da disciplina **Organização e Arquitetura de Computadores** — Universidade Federal de Sergipe (UFS), 2026.2.
> Jogo da Velha completo, escrito 100% em Assembly RISC-V e executado no simulador **RARS**, com três modos de jogo — incluindo uma CPU **imbatível** baseada no algoritmo **Minimax com poda Alfa-Beta**.

**Repositório:** https://github.com/Brunotg09/jogo-da-velha-Assembly.git

## 👥 Equipe

| Nome |
|---|
| Bruno Antonio Carvalho Gois |
| Matheus Santiago Silva |
| Mikael Francisco Rezende De Jesus |

---

## 📑 Sumário

1. [Visão geral](#-visão-geral)
2. [Como executar](#-como-executar)
3. [Como jogar](#-como-jogar)
4. [Como o projeto foi construído](#-como-o-projeto-foi-construído)
5. [Como o programa funciona](#-como-o-programa-funciona)
   - [Mapa de memória (segmento `.data`)](#51-mapa-de-memória-segmento-data)
   - [Representação do tabuleiro](#52-representação-do-tabuleiro)
   - [Fluxo geral do programa](#53-fluxo-geral-do-programa)
   - [Referência das funções](#54-referência-das-funções)
   - [Leitura e validação de entrada](#55-leitura-e-validação-de-entrada)
   - [Detecção de vitória e empate](#56-detecção-de-vitória-e-empate)
   - [CPU fácil](#57-cpu-fácil-modo-2)
   - [CPU impossível (Minimax + Alfa-Beta)](#58-cpu-impossível-modo-3--minimax--poda-alfa-beta)
   - [Convenções de registradores e pilha](#59-convenções-de-registradores-e-pilha)
   - [Ecalls utilizadas](#510-ecalls-do-rars-utilizadas)
6. [Testes sugeridos](#-testes-sugeridos)
7. [Limitações e melhorias futuras](#-limitações-e-melhorias-futuras)

---

## 🔎 Visão geral

| Característica | Detalhe |
|---|---|
| Arquitetura | RISC-V 32 bits, extensões base + **M** (usa `mul`) |
| Simulador | [RARS](https://github.com/TheThirdOne/rars) (RISC-V Assembler and Runtime Simulator) |
| Arquivo principal | `jogo_da_velha.asm` |
| Modos | `[1]` Dois jogadores · `[2]` CPU fácil · `[3]` CPU impossível |
| Placar | Vitórias de X, vitórias de O e empates (mantido entre partidas) |
| Extras | Alternância de quem começa, indicação da última jogada, validação de entrada |

---

## ▶️ Como executar

### Pré-requisitos
- **Java** (JRE 8 ou superior)
- **RARS** — baixe o `.jar` em <https://github.com/TheThirdOne/rars/releases>

### Pelo RARS (interface gráfica)
1. Abra o RARS: `java -jar rars.jar`
2. `File → Open…` e escolha `jogo_da_velha.asm`.
3. Clique em **Assemble** (F3) e depois em **Run** (F5).
4. Use o painel **Run I/O** para digitar as opções e ver o jogo.

### Pelo terminal (sem interface)
```bash
java -jar rars.jar nc jogo_da_velha.asm
```
> A flag `nc` desliga a mensagem de copyright.

---

## 🕹️ Como jogar

### Menu principal
```
Escolha o modo de jogo:
  [1] Dois Jogadores (Local)
  [2] Contra Computador - Facil (Aleatorio)
  [3] Contra Computador - Impossivel (botIA)
  [0] Sair
Opcao:
```

### Durante a partida
As casas são numeradas de **1 a 9**, como no teclado numérico:

```
   1 | 2 | 3
  ---+---+---
   4 | 5 | 6
  ---+---+---
   7 | 8 | 9
```

- Digite o número da casa e pressione **ENTER**.
- Digite **0** para abandonar a partida e voltar ao menu.
- Entrada inválida (letra, número fora de 1–9, mais de um caractere) ou casa ocupada → o jogo avisa e pede de novo.
- Ao final, o placar é atualizado e o jogo espera **ENTER** para voltar ao menu.
- **X** começa a primeira partida; depois quem começa **alterna** a cada partida.

### Modos
| Modo | Quem joga de X | Quem joga de O |
|---|---|---|
| 1 | Humano | Humano |
| 2 | Humano | CPU (casa livre aleatória) |
| 3 | Humano | CPU **botIA** (Minimax — nunca perde) |

> No modo 3, o melhor resultado possível contra a CPU é **empate**.

---

## 🛠️ Como o projeto foi construído

O desenvolvimento foi feito de forma **incremental**: cada etapa produzia um programa que já rodava no RARS, e a etapa seguinte só era iniciada depois de testar a anterior. A ordem abaixo reflete a estrutura do código.

### Etapa 1 — Entrada e saída básicas
Antes de qualquer lógica de jogo, foram criadas as três rotinas que "embrulham" as *ecalls* do RARS (`imprimir_texto`, `imprimir_char`, `imprimir_numero`). Todo o resto do programa usa apenas essas rotinas, o que evita repetir `li a7, ...` / `ecall` pelo código.

### Etapa 2 — Estrutura de dados do tabuleiro
Decidiu-se guardar o tabuleiro como um **vetor de 9 bytes** em `.data`, cada byte contendo o **caractere ASCII** da casa (`'1'`…`'9'` se livre, `'X'` ou `'O'` se ocupada). Essa escolha simplifica muito:
- Imprimir o tabuleiro = imprimir os 9 bytes diretamente (casas livres já mostram seu número).
- Testar se uma casa está livre = comparar com `88` ('X') e `79` ('O').
- Desfazer uma jogada = regravar `'1' + índice` (49 + índice).

### Etapa 3 — Desenho do tabuleiro e laço do menu
Implementação de `imprimir_tabuleiro` (dois laços aninhados, linha × coluna, com o índice calculado por `linha*3 + coluna` usando `mul` — por isso o alvo é RV32**IM**), `imprimir_placar`, o `banner` e o `loop_menu`.

### Etapa 4 — Partida entre dois jogadores
Criação do ciclo de turno (`loop_turno`): mostrar última jogada → desenhar tabuleiro → verificar fim → pedir jogada → trocar jogador. Aqui nasceram `ler_digito` (validação rigorosa da entrada), `ler_jogada`, `trocar_jogador` e `iniciar_tabuleiro`.

### Etapa 5 — Detecção de vitória e empate
`verificar_vencedor` usa uma **tabela de 8 linhas vencedoras** (`linhas_vitoria`) em vez de 8 blocos `if` repetidos: o mesmo laço testa linhas, colunas e diagonais. Se ninguém venceu, procura uma casa livre; se não houver, é empate. Em seguida foram criados o placar e a alternância de quem começa.

### Etapa 6 — CPU fácil
`ia_facil_jogada` sorteia uma casa com a *ecall* 42 e, se estiver ocupada, **avança circularmente** até achar uma livre. Isso garante uma jogada válida sem precisar repetir o sorteio.

### Etapa 7 — CPU impossível (botIA, baseada em Minimax)
Passo mais complexo do projeto. Foi implementado de forma **recursiva**, respeitando a convenção de chamadas do RISC-V (salvar `ra` e os registradores `s0–s7` na pilha). Depois de funcionando, foram adicionadas duas otimizações:
1. **Poda Alfa-Beta** — descarta ramos que não podem mudar o resultado.
2. **Ordem de jogadas** (`ordem_jogadas`: centro → cantos → laterais) — testar primeiro as melhores casas faz a poda cortar mais.

### Etapa 8 — Acabamento
Mensagem de "última jogada" (diferenciando humano e computador), tratamento de `\r\n` na leitura (compatibilidade Windows) e organização do código em blocos comentados com nomes em português.

---

## ⚙️ Como o programa funciona

### 5.1 Mapa de memória (segmento `.data`)

| Rótulo | Tipo | Função |
|---|---|---|
| `banner`, `msg_*` | `.asciz` | Textos exibidos ao usuário |
| `sep_linha`, `sep_coluna`, `margem_esq` | `.asciz` | Peças gráficas do tabuleiro |
| `linhas_vitoria` | `.byte` × 24 | As 8 trincas de índices que formam uma linha vencedora |
| `ordem_jogadas` | `.byte` × 9 | Ordem de avaliação no Minimax: `4,0,2,6,8,1,3,5,7` |
| `inicia_partida` | `.byte` | Quem inicia a **próxima** partida (88 = X, 79 = O) |
| `modo` | `.byte` | Modo atual: 1, 2 ou 3 |
| `jogador_atual` | `.byte` | De quem é a vez (88 ou 79) |
| `ultimo_jogador` / `ultima_jogada` | `.byte` | Quem jogou por último e em qual casa (1–9) |
| `tabuleiro` | `.space 9` | As 9 casas |
| `buf_entrada` | `.space 64` | Buffer do teclado |
| `placar_x`, `placar_o`, `placar_empates` | `.word` | Contadores (alinhados em 4 bytes com `.align 2`) |

**Códigos ASCII usados no programa**

| Valor | Caractere | Significado |
|---|---|---|
| 88 | `X` | Jogador X |
| 79 | `O` | Jogador O |
| 68 | `D` | Retorno de "empate" (*Draw*) |
| 49–57 | `1`–`9` | Casa livre |
| 48 / 57 | `0` / `9` | Limites de dígito válido |

### 5.2 Representação do tabuleiro

```
índice:     0 1 2 3 4 5 6 7 8
casa:       1 2 3 4 5 6 7 8 9      (número que o jogador digita = índice + 1)
conteúdo:  '1' '2' 'X' '4' 'O' '6' '7' '8' '9'   (exemplo)
```

Conversão: **casa digitada → índice** = `casa − 1`; **índice → caractere livre** = `índice + 49`.

Linhas vencedoras (`linhas_vitoria`), como índices:

```
Linhas:     (0,1,2) (3,4,5) (6,7,8)
Colunas:    (0,3,6) (1,4,7) (2,5,8)
Diagonais:  (0,4,8) (2,4,6)
```

### 5.3 Fluxo geral do programa

```
            ┌────────────┐
            │   main     │  banner
            └─────┬──────┘
                  ▼
            ┌────────────┐   0 ──▶ sair_programa
   ┌───────▶│ loop_menu  │
   │        └─────┬──────┘   1,2,3 (grava `modo`)
   │              ▼
   │        ┌──────────────┐
   │        │ jogar_partida│  zera tabuleiro, define quem começa
   │        └─────┬────────┘
   │              ▼
   │        ┌──────────────┐
   │   ┌───▶│  loop_turno  │  última jogada · tabuleiro
   │   │    └─────┬────────┘
   │   │          ▼
   │   │   verificar_vencedor ──▶ X / O / empate ──▶ atualiza placar ──┐
   │   │          │ (0 = continua)                                     │
   │   │          ▼                                                    │
   │   │   de quem é a vez?                                            │
   │   │    ├─ humano ──▶ ler_jogada (valida) ─┐                       │
   │   │    ├─ CPU fácil ──▶ ia_facil_jogada ──┤                       │
   │   │    └─ CPU botIA ▶ botIA_jogada ┤                       │
   │   │                                       ▼                       │
   │   └─────────────── trocar_jogador ◀───────┘                       │
   │                                                                   │
   └──────────── fim_partida ◀── aguardar_enter ◀─────────────────────┘
```

**Detalhe importante:** a CPU sempre joga com **O**. No `loop_turno`, se for a vez de X → humano; se for a vez de O, o programa consulta `modo`: 2 → CPU fácil, 3 → CPU botIA, 1 → cai no turno humano (segundo jogador).

### 5.4 Referência das funções

| Função | Entrada | Saída | O que faz |
|---|---|---|---|
| `main` | — | — | Mostra o banner e entra no menu |
| `loop_menu` | — | — | Placar + menu; lê opção; chama `jogar_partida` |
| `jogar_partida` | — | — | Reinicia o jogo e executa o ciclo de turnos até acabar |
| `loop_turno` | — | — | Redesenha, verifica fim e despacha o turno |
| `iniciar_tabuleiro` | — | — | Preenche `'1'`…`'9'` |
| `trocar_jogador` | — | — | Alterna `jogador_atual` entre X e O |
| `imprimir_placar` | — | — | Exibe `PLACAR -> X: n \| O: n \| Empates: n` |
| `imprimir_tabuleiro` | — | — | Desenha o tabuleiro 3×3 |
| `imprimir_ultima_jogada` | — | — | Mostra quem jogou e em qual casa |
| `verificar_vencedor` | — | `a0` | `88` X · `79` O · `68` empate · `0` continua |
| `ler_digito` | — | `a0` | Dígito 0–9 ou `-1` se inválido |
| `ia_facil_jogada` | — | `a0` | Índice 0–8 de uma casa livre aleatória |
| `botIA_jogada` | — | `a0` | Índice 0–8 da melhor casa |
| `botIA_avaliar` | `a0..a3` | `a0` | Pontuação da posição (recursivo) |
| `imprimir_texto` / `imprimir_char` / `imprimir_numero` | `a0` | — | Wrappers das ecalls 4 / 11 / 1 |

### 5.5 Leitura e validação de entrada

`ler_digito` lê uma linha inteira com a ecall 8 e só aceita **exatamente um dígito** seguido de fim de linha. Assim, entradas como `12`, `5x`, `abc` ou linha vazia são **rejeitadas** em vez de serem interpretadas pela metade.

```
1º caractere entre '0' e '9'?          não → inválido (-1)
2º caractere é '\n' ou fim de string?  sim → válido  (a0 = dígito − 48)
2º caractere é '\r'?                   sim → 3º deve ser '\n' ou fim → válido
qualquer outro                         → inválido (-1)
```

O tratamento de `\r` garante que o jogo funcione tanto em Windows quanto em Linux/macOS.

Em `ler_jogada` ainda são checados: `0` (voltar ao menu), faixa 1–9 e se a casa já está ocupada.

### 5.6 Detecção de vitória e empate

`verificar_vencedor` faz duas passadas:

1. **Linhas vencedoras** — para cada uma das 8 linhas, carrega os 3 índices de `linhas_vitoria`, lê as 3 casas e compara: se as três forem iguais **e** forem `X` ou `O`, devolve esse caractere. (Comparar com 'X'/'O' é necessário porque três casas iguais poderiam, em teoria, ser o mesmo dígito livre.)
2. **Casas livres** — se ninguém venceu, procura qualquer casa que não seja `X`/`O`. Se achar, devolve `0` (jogo continua); se não achar, devolve `68` (`'D'`, empate).

### 5.7 CPU fácil (modo 2)

```
sorteio = ecall 42 → número em 0..8
repetir até 9 vezes:
    se tabuleiro[sorteio] está livre → jogue aqui
    senão sorteio = (sorteio + 1) mod 9
```

A volta circular garante que sempre se encontre uma casa livre. (O limite superior da ecall 42 no RARS é **exclusivo**, por isso é passado `9` para sortear 0–8.)

### 5.8 CPU impossível (modo 3) — Minimax + poda Alfa-Beta

#### A ideia
O Minimax simula **todas as continuações possíveis** do jogo. Assume que:
- **O (CPU)** sempre escolhe a jogada que **maximiza** a pontuação;
- **X (humano)** sempre escolhe a jogada que **minimiza** a pontuação (joga o melhor possível).

Como o Jogo da Velha é pequeno (no máximo 9! = 362.880 sequências), a busca chega ao final do jogo em todas as posições — por isso a CPU nunca erra.

#### Pontuação
| Resultado no fim da simulação | Pontuação |
|---|---|
| O vence | `10 − profundidade` |
| X vence | `profundidade − 10` |
| Empate | `0` |

Subtrair a **profundidade** faz a CPU preferir **vencer mais rápido** e **perder mais devagar** (se a derrota fosse inevitável).

#### Função raiz — `botIA_jogada`
Para cada casa livre (na ordem de `ordem_jogadas`):
1. Joga `O` na casa (simulação);
2. Chama `botIA_avaliar(profundidade=0, eh_max=0, alfa=melhor_até_agora, beta=+1000)`;
3. **Desfaz** a jogada (regrava `índice + 49`);
4. Se a pontuação for **estritamente maior** que a melhor, guarda a casa.

Retorna a melhor casa em `a0`.

#### Função recursiva — `botIA_avaliar(a0=profundidade, a1=eh_max, a2=alfa, a3=beta)`

```
se verificar_vencedor() terminou o jogo → devolve pontuação do resultado

se eh_max == 0 (vez de X, minimiza):
    melhor = +1000
    para cada casa livre:
        joga X; v = botIA_avaliar(prof+1, eh_max=1, alfa, beta); desfaz
        melhor = min(melhor, v)
        beta   = min(beta, melhor)
        se alfa >= beta: PODA (para o laço)
senão (vez de O, maximiza):
    melhor = -1000
    para cada casa livre:
        joga O; v = botIA_avaliar(prof+1, eh_max=0, alfa, beta); desfaz
        melhor = max(melhor, v)
        alfa   = max(alfa, melhor)
        se alfa >= beta: PODA
devolve melhor
```

#### Poda Alfa-Beta
- **alfa** = melhor valor que o maximizador já garantiu; **beta** = melhor valor que o minimizador já garantiu.
- Quando `alfa ≥ beta`, o jogador adversário jamais permitiria chegar a essa posição, então o restante dos filhos é **ignorado**. O resultado final é idêntico ao do Minimax puro, mas com muito menos nós visitados.

#### Ordem das jogadas
`ordem_jogadas = 4,0,2,6,8,1,3,5,7` → **centro**, depois **cantos**, depois **laterais**. Casas centrais/cantos geram mais ameaças; avaliá-las primeiro faz as podas acontecerem cedo.

### 5.9 Convenções de registradores e pilha

| Registradores | Uso no projeto |
|---|---|
| `a0–a1` | Argumentos e retorno das rotinas de E/S; `a0` também é retorno das funções |
| `a2–a3` | Em `verificar_vencedor`: valores comparados · em `botIA_avaliar`: alfa e beta |
| `a7` | Número da ecall |
| `t0–t6` | Temporários (não preservados entre chamadas) |
| `s0–s7` | Preservados (salvos na pilha) — usados em `imprimir_tabuleiro`, `botIA_jogada` e `botIA_avaliar` |
| `ra` | Endereço de retorno — salvo na pilha em toda função que chama outra |
| `sp` | Pilha, cresce para endereços menores |

**Quadros de pilha**

| Função | Tamanho | Conteúdo salvo |
|---|---|---|
| `jogar_partida`, `imprimir_placar`, `imprimir_ultima_jogada` | 16 bytes | `ra` |
| `imprimir_tabuleiro` | 16 bytes | `ra`, `s0`, `s1` |
| `botIA_jogada` | 48 bytes | `ra`, `s0–s4` |
| `botIA_avaliar` | 64 bytes | `ra`, `s0–s7` |

**Mapeamento dos `s` no `botIA_avaliar`**

| Reg. | Conteúdo |
|---|---|
| `s0` | profundidade |
| `s1` | `eh_max` (0 = minimiza / 1 = maximiza) |
| `s2` | posição atual em `ordem_jogadas` |
| `s3` | melhor valor da chamada |
| `s4` | alfa |
| `s5` | beta |
| `s6` | endereço de `tabuleiro` |
| `s7` | casa em teste |

### 5.10 Ecalls do RARS utilizadas

| `a7` | Serviço | Uso no jogo |
|---|---|---|
| 1 | Imprimir inteiro | Placar e número da última jogada |
| 4 | Imprimir string | Menus, mensagens, bordas do tabuleiro |
| 8 | Ler string | Teclado (`ler_digito`, `aguardar_enter`) |
| 10 | Encerrar | Opção `0` do menu |
| 11 | Imprimir caractere | Conteúdo de cada casa |
| 42 | Inteiro aleatório em faixa | CPU fácil |

---

## 🧪 Testes sugeridos

| # | Cenário | Resultado esperado |
|---|---|---|
| 1 | Menu: digitar `7`, `ab`, `12`, ENTER vazio | "Entrada invalida" e menu reexibido |
| 2 | Partida: digitar `0` | Volta ao menu, placar inalterado |
| 3 | Partida: jogar numa casa já ocupada | "Entrada invalida ou casa ocupada!" |
| 4 | Partida: digitar `10`, `-1`, `x` | Rejeitado |
| 5 | Modo 1: X em 1, 2, 3 (O em 4, 5) | Vitória de X, placar X = 1 |
| 6 | Vitória nas colunas e diagonais | Detectada corretamente |
| 7 | Preencher tudo sem vencedor | "EMPATE (DEU VELHA)!" |
| 8 | Duas partidas seguidas | Quem começa alterna (X → O → X …) |
| 9 | Modo 2 várias vezes | CPU nunca joga em casa ocupada |
| 10 | Modo 3: tentar vencer de todas as formas | Nunca vence; no máximo empata |
| 11 | Modo 3: abrir com o centro, canto, lateral | CPU responde corretamente nos três casos |

---

## 🚧 Limitações e melhorias futuras

- A **CPU sempre joga como O** (o humano sempre é X no modo 2 e 3). Uma melhoria seria permitir escolher o lado.
- O modo fácil é puramente aleatório (não bloqueia nem ataca). Poderia existir um modo "médio" que vence/bloqueia quando possível.
- O placar é perdido ao encerrar o programa (fica só na memória).
- A "limpeza" de tela apenas rola o conteúdo antigo para cima (o histórico continua no scroll do terminal).
- Possível extensão: tabuleiro maior (4×4) com Minimax limitado por profundidade.

---

## 📚 Referências

- Patterson & Hennessy — *Computer Organization and Design: RISC-V Edition*
- [RARS — RISC-V Assembler and Runtime Simulator](https://github.com/TheThirdOne/rars)
- [Documentação das ecalls do RARS](https://github.com/TheThirdOne/rars/wiki/Environment-Calls)
- Russell & Norvig — *Artificial Intelligence: A Modern Approach* (Minimax e poda Alfa-Beta)

---

<p align="center">UFS · Organização e Arquitetura de Computadores · 2026.2</p># jogo-da-velha-Assembly
