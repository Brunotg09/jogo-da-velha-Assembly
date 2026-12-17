# ==============================================================================
# JOGO DA VELHA EM ASSEMBLY RISC-V (RV32IM) - SIMULADOR RARS
# ==============================================================================
# Disciplina : Organizacao e Arquitetura de Computadores - UFS
# Autores    : Bruno Antonio Carvalho Gois
#              Matheus Santiago Silva
#              Mikael Francisco Rezende De Jesus
# Repositorio: https://github.com/Brunotg09/jogo-da-velha-Assembly.git
#
# Modos: [1] dois jogadores | [2] CPU facil | [3] CPU impossivel (botIA)
# Ecalls do RARS usadas:
#   1 = imprimir inteiro      4 = imprimir string     8 = ler string
#   10 = encerrar programa   11 = imprimir caractere 42 = inteiro aleatorio (faixa)
# ==============================================================================

# ------------------------------------------------------------------------------
# SEGMENTO DE DADOS
# ------------------------------------------------------------------------------
        .data

# --- Textos exibidos ao usuario (todos terminados em zero com .asciz) ---
banner:             .asciz "\n==========================================\n   JOGO DA VELHA - ASSEMBLY RISC-V (RARS)\n   UFS - Org. e Arq. de Computadores\n==========================================\n"
msg_menu:           .asciz "\nEscolha o modo de jogo:\n  [1] Dois Jogadores (Local)\n  [2] Contra Computador - Facil (Aleatorio)\n  [3] Contra Computador - Impossivel (botIA)\n  [0] Sair\nOpcao: "
msg_placar_ini:     .asciz "\nPLACAR -> X: "
msg_placar_o:       .asciz " | O: "
msg_placar_empates: .asciz " | Empates: "
str_nl:             .asciz "\n"
msg_vez_x:          .asciz "\nVez do Jogador [X] (1-9, ou 0 para menu): "
msg_vez_o:          .asciz "\nVez do Jogador [O] (1-9, ou 0 para menu): "
msg_cpu_pensando:   .asciz "\nComputador [O] pensando...\n"
msg_invalido:       .asciz "Entrada invalida ou casa ocupada! Tente novamente.\n"
msg_vitoria_x:      .asciz "\n>>> VITORIA DO JOGADOR [X]! <<<\n"
msg_vitoria_o:      .asciz "\n>>> VITORIA DO JOGADOR [O]! <<<\n"
msg_empate:         .asciz "\n>>> EMPATE (DEU VELHA)! <<<\n"
msg_continuar:      .asciz "Pressione ENTER para continuar..."
sep_linha:          .asciz "  ---+---+---\n"
sep_coluna:         .asciz " | "
margem_esq:         .asciz "   "
msg_jogada_x:       .asciz "Ultima jogada: Jogador [X] jogou na casa "
msg_jogada_o:       .asciz "Ultima jogada: Jogador [O] jogou na casa "
msg_jogada_cpu:     .asciz "Ultima jogada: Computador [O] jogou na casa "


# --- Tabelas constantes ---
# As 8 linhas vencedoras (3 indices do tabuleiro cada): 3 linhas, 3 colunas, 2 diagonais
linhas_vitoria:     .byte 0,1,2, 3,4,5, 6,7,8, 0,3,6, 1,4,7, 2,5,8, 0,4,8, 2,4,6
# Ordem de teste das casas no botIA: centro, cantos, laterais (melhora a poda)
ordem_jogadas:      .byte 4,0,2,6,8,1,3,5,7

# --- Variaveis de estado do jogo ---
inicia_partida:     .byte 88
modo:               .byte 1
jogador_atual:      .byte 88
ultimo_jogador:     .byte 0
ultima_jogada:      .byte 0
tabuleiro:          .space 9
buf_entrada:        .space 64
            .align 2
placar_x:           .word 0
placar_o:           .word 0
placar_empates:     .word 0

# SEGMENTO DE CODIGO
        .text
        .globl main

# main: mostra o banner e entra no laco do menu principal
main:
        la   a0, banner
        jal  imprimir_texto

# loop_menu: exibe placar e menu, le a opcao e inicia a partida (ou sai)
loop_menu:
        jal  imprimir_placar
        la   a0, msg_menu
        jal  imprimir_texto
        jal  ler_digito
        bltz a0, menu_invalido
        beqz a0, sair_programa
        li   t0, 3
        bgt  a0, t0, menu_invalido
        li   t0, 1
        blt  a0, t0, menu_invalido
        la   t1, modo
        sb   a0, 0(t1)
        jal  jogar_partida
        j    loop_menu

# menu_invalido: avisa o erro e reexibe o menu
menu_invalido:
        la   a0, msg_invalido
        jal  imprimir_texto
        j    loop_menu

# sair_programa: encerra o programa (ecall 10)
sair_programa:
        li   a7, 10
        ecall

# jogar_partida: controla uma partida completa
jogar_partida:
        addi sp, sp, -16
        sw   ra, 12(sp)
        jal  iniciar_tabuleiro
        la   t0, ultimo_jogador
        sb   zero, 0(t0)
        la   t0, ultima_jogada
        sb   zero, 0(t0)
        lb   t0, inicia_partida
        la   t1, jogador_atual
        sb   t0, 0(t1)
        li   t1, 88
        bne  t0, t1, inicia_com_x
        li   t0, 79
        la   t1, inicia_partida
        sb   t0, 0(t1)
        j    loop_turno

# inicia_com_x: proxima partida sera iniciada por X
inicia_com_x:
        li   t0, 88
        la   t1, inicia_partida
        sb   t0, 0(t1)

# loop_turno: ciclo principal de cada jogada
loop_turno:
        jal  imprimir_ultima_jogada
        jal  imprimir_tabuleiro
        jal  verificar_vencedor
        li   t0, 88
        beq  a0, t0, x_venceu
        li   t0, 79
        beq  a0, t0, o_venceu
        li   t0, 68
        beq  a0, t0, deu_empate

        # Decide quem joga: humano ou CPU (a CPU so joga como 'O' nos modos 2 e 3)
        lb   t0, jogador_atual
        li   t1, 79
        bne  t0, t1, turno_humano
        lb   t0, modo
        li   t1, 2
        beq  t0, t1, turno_cpu_facil
        li   t1, 3
        beq  t0, t1, turno_botIA

# turno_humano: mostra o prompt do jogador da vez
turno_humano:
        lb   t0, jogador_atual
        li   t1, 88
        bne  t0, t1, pedir_jogada_o
        la   a0, msg_vez_x
        jal  imprimir_texto
        j    ler_jogada

# pedir_jogada_o: prompt do jogador O
pedir_jogada_o:
        la   a0, msg_vez_o
        jal  imprimir_texto

# ler_jogada: le a casa (1-9), valida e grava a jogada no tabuleiro
ler_jogada:
        jal  ler_digito
        beqz a0, fim_partida
        li   t0, 1
        blt  a0, t0, jogada_invalida
        li   t0, 9
        bgt  a0, t0, jogada_invalida
        addi t0, a0, -1
        la   t1, tabuleiro
        add  t1, t1, t0
        lb   t2, 0(t1)
        li   t3, 88
        beq  t2, t3, jogada_invalida
        li   t3, 79
        beq  t2, t3, jogada_invalida
        lb   t2, jogador_atual
        la   t3, ultimo_jogador
        sb   t2, 0(t3)
        la   t3, ultima_jogada
        sb   a0, 0(t3)
        sb   t2, 0(t1)
        jal  trocar_jogador
        j    loop_turno

# jogada_invalida: avisa o erro e pede a jogada novamente
jogada_invalida:
        la   a0, msg_invalido
        jal  imprimir_texto
        j    turno_humano

# turno_cpu_facil: CPU joga em uma casa livre escolhida aleatoriamente
turno_cpu_facil:
        la   a0, msg_cpu_pensando
        jal  imprimir_texto
        jal  botIA_facil_jogada
        la   t0, tabuleiro
        add  t0, t0, a0
        li   t1, 79
        sb   t1, 0(t0)
        addi t2, a0, 1
        la   t0, ultima_jogada
        sb   t2, 0(t0)
        la   t0, ultimo_jogador
        sb   t1, 0(t0)
        jal  trocar_jogador
        j    loop_turno

# turno_botIA: CPU joga a melhor jogada possivel (nunca perde)
turno_botIA:
        la   a0, msg_cpu_pensando
        jal  imprimir_texto
        jal  botIA_jogada
        la   t0, tabuleiro
        add  t0, t0, a0
        li   t1, 79
        sb   t1, 0(t0)
        addi t2, a0, 1
        la   t0, ultima_jogada
        sb   t2, 0(t0)
        la   t0, ultimo_jogador
        sb   t1, 0(t0)
        jal  trocar_jogador
        j    loop_turno

# Fim de partida: atualiza o placar e mostra a mensagem do resultado
# x_venceu: soma 1 no placar de X
x_venceu:
        la   t0, placar_x
        lw   t1, 0(t0)
        addi t1, t1, 1
        sw   t1, 0(t0)
        la   a0, msg_vitoria_x
        jal  imprimir_texto
        j    aguardar_enter

# o_venceu: soma 1 no placar de O
o_venceu:
        la   t0, placar_o
        lw   t1, 0(t0)
        addi t1, t1, 1
        sw   t1, 0(t0)
        la   a0, msg_vitoria_o
        jal  imprimir_texto
        j    aguardar_enter

# deu_empate: soma 1 no placar de empates
deu_empate:
        la   t0, placar_empates
        lw   t1, 0(t0)
        addi t1, t1, 1
        sw   t1, 0(t0)
        la   a0, msg_empate
        jal  imprimir_texto

# aguardar_enter: pausa ate o jogador pressionar ENTER
aguardar_enter:
        la   a0, msg_continuar
        jal  imprimir_texto
        la   a0, buf_entrada
        li   a1, 64
        li   a7, 8
        ecall

# fim_partida: restaura o retorno e volta ao menu principal
fim_partida:
        lw   ra, 12(sp)
        addi sp, sp, 16
        ret

# iniciar_tabuleiro: preenche as 9 casas com os caracteres '1' a '9'
iniciar_tabuleiro:
        la   t0, tabuleiro
        li   t1, 0
iniciar_tabuleiro_laco:
        addi t2, t1, 49
        add  t3, t0, t1
        sb   t2, 0(t3)
        addi t1, t1, 1
        li   t2, 9
        blt  t1, t2, iniciar_tabuleiro_laco
        ret

# trocar_jogador: alterna jogador_atual entre 'X' (88) e 'O' (79)
trocar_jogador:
        lb   t0, jogador_atual
        li   t1, 88
        bne  t0, t1, trocar_para_x
        li   t0, 79
        la   t1, jogador_atual
        sb   t0, 0(t1)
        ret
trocar_para_x:
        li   t0, 88
        la   t1, jogador_atual
        sb   t0, 0(t1)
        ret

# imprimir_placar: exibe "PLACAR -> X: n | O: n | Empates: n"
imprimir_placar:
        addi sp, sp, -16
        sw   ra, 12(sp)
        la   a0, msg_placar_ini
        jal  imprimir_texto
        la   t0, placar_x
        lw   a0, 0(t0)
        jal  imprimir_numero
        la   a0, msg_placar_o
        jal  imprimir_texto
        la   t0, placar_o
        lw   a0, 0(t0)
        jal  imprimir_numero
        la   a0, msg_placar_empates
        jal  imprimir_texto
        la   t0, placar_empates
        lw   a0, 0(t0)
        jal  imprimir_numero
        la   a0, str_nl
        jal  imprimir_texto
        lw   ra, 12(sp)
        addi sp, sp, 16
        ret

# imprimir_tabuleiro: desenha o tabuleiro 3x3 com separadores
imprimir_tabuleiro:
        addi sp, sp, -16
        sw   ra, 12(sp)
        sw   s0, 8(sp)
        sw   s1, 4(sp)
        li   s0, 0
laco_linha_tab:
        la   a0, margem_esq
        jal  imprimir_texto
        li   s1, 0
laco_coluna_tab:
        li   t0, 3
        mul  t1, s0, t0
        add  t1, t1, s1
        la   t2, tabuleiro
        add  t2, t2, t1
        lb   a0, 0(t2)
        jal  imprimir_char
        li   t0, 2
        beq  s1, t0, prox_coluna_tab
        la   a0, sep_coluna
        jal  imprimir_texto
prox_coluna_tab:
        addi s1, s1, 1
        li   t0, 3
        blt  s1, t0, laco_coluna_tab
        la   a0, str_nl
        jal  imprimir_texto
        li   t0, 2
        beq  s0, t0, prox_linha_tab
        la   a0, sep_linha
        jal  imprimir_texto
prox_linha_tab:
        addi s0, s0, 1
        li   t0, 3
        blt  s0, t0, laco_linha_tab
        lw   s1, 4(sp)
        lw   s0, 8(sp)
        lw   ra, 12(sp)
        addi sp, sp, 16
        ret

# imprimir_ultima_jogada: mostra "Ultima jogada: ... jogou na casa N"
imprimir_ultima_jogada:
        addi sp, sp, -16
        sw   ra, 12(sp)
        lb   t0, ultimo_jogador
        beqz t0, imprimir_ultima_jogada_fim
        li   t1, 88
        beq  t0, t1, imprimir_ultima_jogada_x
        lb   t1, modo
        li   t2, 1
        bne  t1, t2, imprimir_ultima_jogada_cpu
        la   a0, msg_jogada_o
        j    imprimir_ultima_jogada_prefixo
imprimir_ultima_jogada_x:
        la   a0, msg_jogada_x
        j    imprimir_ultima_jogada_prefixo
imprimir_ultima_jogada_cpu:
        la   a0, msg_jogada_cpu
imprimir_ultima_jogada_prefixo:
        jal  imprimir_texto
        lb   a0, ultima_jogada
        jal  imprimir_numero
        la   a0, str_nl
        jal  imprimir_texto
imprimir_ultima_jogada_fim:
        lw   ra, 12(sp)
        addi sp, sp, 16
        ret

# verificar_vencedor: analisa o tabuleiro
verificar_vencedor:
        li   t0, 0
        la   t1, linhas_vitoria
        la   t2, tabuleiro
laco_linhas_vitoria:
        li   t3, 3
        mul  t3, t0, t3
        add  t3, t1, t3
        lbu  t4, 0(t3)
        lbu  t5, 1(t3)
        lbu  t6, 2(t3)
        add  t3, t2, t4
        lb   a2, 0(t3)
        add  t3, t2, t5
        lb   a3, 0(t3)
        bne  a2, a3, prox_linha_vitoria
        add  t3, t2, t6
        lb   a3, 0(t3)
        bne  a2, a3, prox_linha_vitoria
        li   t4, 88
        beq  a2, t4, vencedor_encontrado
        li   t4, 79
        beq  a2, t4, vencedor_encontrado
prox_linha_vitoria:
        addi t0, t0, 1
        li   t3, 8
        blt  t0, t3, laco_linhas_vitoria

        # Sem vencedor: se existir casa livre o jogo continua, senao e empate
        li   t0, 0
laco_casas_livres:
        add  t1, t2, t0
        lb   t3, 0(t1)
        li   t4, 88
        beq  t3, t4, prox_casa_livre
        li   t4, 79
        beq  t3, t4, prox_casa_livre
        li   a0, 0
        ret
prox_casa_livre:
        addi t0, t0, 1
        li   t4, 9
        blt  t0, t4, laco_casas_livres
        li   a0, 68
        ret
vencedor_encontrado:
        mv   a0, a2
        ret

# ler_digito: le uma linha do teclado e aceita somente UM digito '0'-'9'
ler_digito:
        la   a0, buf_entrada
        li   a1, 64
        li   a7, 8
        ecall
        la   t0, buf_entrada
        lbu  t1, 0(t0)
        li   t2, 48
        blt  t1, t2, ler_digito_invalido
        li   t2, 57
        bgt  t1, t2, ler_digito_invalido
        lbu  t3, 1(t0)
        li   t2, 10
        beq  t3, t2, ler_digito_valido
        li   t2, 13
        beq  t3, t2, ler_digito_verifica_cr
        beqz t3, ler_digito_valido
        j    ler_digito_invalido
ler_digito_verifica_cr:
        lbu  t3, 2(t0)
        li   t2, 10
        beq  t3, t2, ler_digito_valido
        beqz t3, ler_digito_valido
        j    ler_digito_invalido
ler_digito_valido:
        addi a0, t1, -48
        ret
ler_digito_invalido:
        li   a0, -1
        ret

# botIA_facil_jogada: escolhe uma casa livre "aleatoria"
botIA_facil_jogada:
        li   a0, 0
        li   a1, 9
        li   a7, 42
        ecall
        mv   t0, a0
        li   t1, 0
        la   t2, tabuleiro
botIA_facil_sondar:
        add  t3, t2, t0
        lb   t4, 0(t3)
        li   t5, 88
        beq  t4, t5, botIA_facil_avancar
        li   t5, 79
        beq  t4, t5, botIA_facil_avancar
        mv   a0, t0
        ret
botIA_facil_avancar:
        addi t0, t0, 1
        li   t5, 9
        blt  t0, t5, botIA_facil_contar
        li   t0, 0
botIA_facil_contar:
        addi t1, t1, 1
        li   t5, 9
        blt  t1, t5, botIA_facil_sondar
        li   a0, 0
        ret

# botIA_jogada: jogada da CPU "impossivel" (escolhe a melhor casa)
botIA_jogada:
        addi sp, sp, -48
        sw   ra, 44(sp)
        sw   s0, 40(sp)
        sw   s1, 36(sp)
        sw   s2, 32(sp)
        sw   s3, 28(sp)
        sw   s4, 24(sp)
        li   s0, -1000
        li   s1, 0
        li   s2, 0
        la   s3, tabuleiro
botIA_raiz_laco:
        li   t0, 9
        bge  s2, t0, botIA_raiz_fim
        la   t0, ordem_jogadas
        add  t0, t0, s2
        lbu  s4, 0(t0)
        add  t1, s3, s4
        lb   t2, 0(t1)
        li   t3, 88
        beq  t2, t3, botIA_raiz_prox
        li   t3, 79
        beq  t2, t3, botIA_raiz_prox
        li   t3, 79
        sb   t3, 0(t1)
        li   a0, 0
        li   a1, 0
        mv   a2, s0
        li   a3, 1000
        jal  botIA_avaliar
        add  t1, s3, s4
        addi t2, s4, 49
        sb   t2, 0(t1)
        ble  a0, s0, botIA_raiz_prox
        mv   s0, a0
        mv   s1, s4
botIA_raiz_prox:
        addi s2, s2, 1
        j    botIA_raiz_laco
botIA_raiz_fim:
        mv   a0, s1
        lw   s4, 24(sp)
        lw   s3, 28(sp)
        lw   s2, 32(sp)
        lw   s1, 36(sp)
        lw   s0, 40(sp)
        lw   ra, 44(sp)
        addi sp, sp, 48
        ret

# botIA_avaliar: algoritmo do bot com poda alfa-beta (retorna a pontuacao em a0)
botIA_avaliar:
        addi sp, sp, -64
        sw   ra, 60(sp)
        sw   s0, 56(sp)
        sw   s1, 52(sp)
        sw   s2, 48(sp)
        sw   s3, 44(sp)
        sw   s4, 40(sp)
        sw   s5, 36(sp)
        sw   s6, 32(sp)
        sw   s7, 28(sp)
        mv   s0, a0
        mv   s1, a1
        mv   s4, a2
        mv   s5, a3
        # Caso base: o jogo acabou?
        jal  verificar_vencedor
        li   t0, 79
        beq  a0, t0, botIA_o_venceu
        li   t0, 88
        beq  a0, t0, botIA_x_venceu
        li   t0, 68
        beq  a0, t0, botIA_empate
        la   s6, tabuleiro
        li   s2, 0
        bnez s1, botIA_ramo_max

        # --- Ramo MIN (vez de X): escolhe a jogada de menor pontuacao ---
        li   s3, 1000
botIA_min_laco:
        li   t0, 9
        bge  s2, t0, botIA_retorna
        la   t0, ordem_jogadas
        add  t0, t0, s2
        lbu  s7, 0(t0)
        add  t1, s6, s7
        lb   t2, 0(t1)
        li   t3, 88
        beq  t2, t3, botIA_min_prox
        li   t3, 79
        beq  t2, t3, botIA_min_prox
        li   t3, 88
        sb   t3, 0(t1)
        addi a0, s0, 1
        li   a1, 1
        mv   a2, s4
        mv   a3, s5
        jal  botIA_avaliar
        mv   t4, a0
        add  t1, s6, s7
        addi t2, s7, 49
        sb   t2, 0(t1)
        bge  t4, s3, botIA_min_atualiza_beta
        mv   s3, t4
botIA_min_atualiza_beta:
        bge  s3, s5, botIA_min_poda
        mv   s5, s3
botIA_min_poda:
        bge  s4, s5, botIA_retorna
botIA_min_prox:
        addi s2, s2, 1
        j    botIA_min_laco

        # --- Ramo MAX (vez de O): escolhe a jogada de maior pontuacao ---
botIA_ramo_max:
        li   s3, -1000
botIA_max_laco:
        li   t0, 9
        bge  s2, t0, botIA_retorna
        la   t0, ordem_jogadas
        add  t0, t0, s2
        lbu  s7, 0(t0)
        add  t1, s6, s7
        lb   t2, 0(t1)
        li   t3, 88
        beq  t2, t3, botIA_max_prox
        li   t3, 79
        beq  t2, t3, botIA_max_prox
        li   t3, 79
        sb   t3, 0(t1)
        addi a0, s0, 1
        li   a1, 0
        mv   a2, s4
        mv   a3, s5
        jal  botIA_avaliar
        mv   t4, a0
        add  t1, s6, s7
        addi t2, s7, 49
        sb   t2, 0(t1)
        ble  t4, s3, botIA_max_atualiza_alfa
        mv   s3, t4
botIA_max_atualiza_alfa:
        bge  s4, s3, botIA_max_poda
        mv   s4, s3
botIA_max_poda:
        bge  s4, s5, botIA_retorna
botIA_max_prox:
        addi s2, s2, 1
        j    botIA_max_laco

# botIA_retorna: devolve o melhor valor calculado no ramo
botIA_retorna:
        mv   a0, s3
        j    botIA_fim
# botIA_o_venceu: O ganhou -> 10 - profundidade
botIA_o_venceu:
        li   a0, 10
        sub  a0, a0, s0
        j    botIA_fim
# botIA_x_venceu: X ganhou -> profundidade - 10
botIA_x_venceu:
        addi a0, s0, -10
        j    botIA_fim
# botIA_empate: empate -> 0
botIA_empate:
        li   a0, 0
# botIA_fim: restaura os registradores e retorna
botIA_fim:
        lw   s7, 28(sp)
        lw   s6, 32(sp)
        lw   s5, 36(sp)
        lw   s4, 40(sp)
        lw   s3, 44(sp)
        lw   s2, 48(sp)
        lw   s1, 52(sp)
        lw   s0, 56(sp)
        lw   ra, 60(sp)
        addi sp, sp, 64
        ret

# Rotinas auxiliares de E/S (wrappers das ecalls do RARS)
# imprimir_texto: imprime a string apontada por a0 (ecall 4)
imprimir_texto:
        li   a7, 4
        ecall
        ret

# imprimir_char: imprime o caractere em a0 (ecall 11)
imprimir_char:
        li   a7, 11
        ecall
        ret

# imprimir_numero: imprime o inteiro em a0 (ecall 1)
imprimir_numero:
        li   a7, 1
        ecall
        ret