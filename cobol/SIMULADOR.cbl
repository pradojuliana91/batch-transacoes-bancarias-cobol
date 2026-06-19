       IDENTIFICATION DIVISION.
       PROGRAM-ID. SIMULADOR.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ARQ-CLIENTES ASSIGN TO 'CLIENTES.TXT'
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS WS-FS-CLIENTES.

           SELECT ARQ-TRANSACOES ASSIGN TO 'TRANSACOES.TXT'
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS WS-FS-TRANSACOES.

           SELECT ARQ-LOGS ASSIGN TO 'ERROS.TXT'
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS WS-FS-LOGS.

           SELECT DB-CLIENTES ASSIGN TO 'DB-CLIENTES.DAT'
                  ORGANIZATION IS INDEXED
                  ACCESS MODE IS DYNAMIC
                  RECORD KEY IS DB-CLI-ID
                  FILE STATUS IS WS-FS-DB-CLI.

           SELECT DB-ERROS ASSIGN TO 'DB-ERROS.DAT'
                  ORGANIZATION IS INDEXED
                  ACCESS MODE IS DYNAMIC
                  RECORD KEY IS DB-ERR-ID
                  FILE STATUS IS WS-FS-DB-ERR.

       DATA DIVISION.
       FILE SECTION.
       FD  ARQ-CLIENTES.
       01  REG-CLIENTE.
           05 FD-CLI-ID         PIC 9(05).
           05 FD-CLI-NOME       PIC X(15).
           05 FD-CLI-SALDO      PIC 9(09).

       FD  ARQ-TRANSACOES.
       01  REG-TRANSACAO.
           05 FD-TRX-CLI-ID     PIC 9(05).
           05 FD-TRX-ID         PIC 9(05).
           05 FD-TRX-TIPO       PIC X(01).
           05 FD-TRX-VALOR      PIC 9(09).

       FD  ARQ-LOGS.
       01  REG-LOG              PIC X(100).
       FD  DB-CLIENTES.
       01  REG-DB-CLIENTE.
           05 DB-CLI-ID         PIC 9(05).
           05 DB-CLI-NOME       PIC X(30).
           05 DB-CLI-SALDO      PIC 9(09).
           05 DB-DT-ATUALIZ     PIC X(10).

       FD  DB-ERROS.
       01  REG-DB-ERRO.
           05 DB-ERR-ID         PIC 9(05).
           05 DB-ERR-CLI-ID     PIC 9(05).
           05 DB-ERR-DESC       PIC X(50).

       WORKING-STORAGE SECTION.
       01  WS-CONTADORES.
           05 WS-TOTAL-LIDOS    PIC 9(05) VALUE ZEROS.
           05 WS-TOTAL-PROC     PIC 9(05) VALUE ZEROS.
           05 WS-TOTAL-ERROS    PIC 9(05) VALUE ZEROS.
           05 WS-ID-ERRO-SEQ    PIC 9(05) VALUE 1.

       01  WS-FLAGS.
           05 WS-EOF-CLIENTES   PIC X(01) VALUE 'N'.
           05 WS-EOF-TRANS      PIC X(01) VALUE 'N'.

       01  WS-FILE-STATUS.
           05 WS-FS-CLIENTES    PIC X(02).
           05 WS-FS-TRANSACOES  PIC X(02).
           05 WS-FS-LOGS        PIC X(02).
           05 WS-FS-DB-CLI      PIC X(02).
           05 WS-FS-DB-ERR      PIC X(02).

       01  WS-VARIAVEIS-AUXILIARES.
           05 WS-NOVO-SALDO     PIC S9(09).
           05 WS-MENSAGEM-ERRO  PIC X(50).
           05 WS-PAUSA          PIC X(01).

       PROCEDURE DIVISION.
       1000-PRINCIPAL.
           PERFORM 1100-ABRIR-ARQUIVOS.

           READ ARQ-CLIENTES AT END MOVE 'S' TO WS-EOF-CLIENTES
           END-READ.
           PERFORM 2000-PROCESSA-CLIENTES
              UNTIL WS-EOF-CLIENTES = 'S'.

           READ ARQ-TRANSACOES AT END MOVE 'S' TO WS-EOF-TRANS END-READ.
           PERFORM 3000-PROCESSA-TRANSACOES THRU 3000-FIM
              UNTIL WS-EOF-TRANS = 'S'.

           PERFORM 4000-FINALIZAR-PROGRAMA.
           STOP RUN.

       1100-ABRIR-ARQUIVOS.
           OPEN INPUT ARQ-CLIENTES.
           OPEN INPUT ARQ-TRANSACOES.
           OPEN OUTPUT ARQ-LOGS.

           OPEN I-O DB-CLIENTES.
           IF WS-FS-DB-CLI = '35'
               OPEN OUTPUT DB-CLIENTES
               CLOSE DB-CLIENTES
               OPEN I-O DB-CLIENTES
           END-IF.

           OPEN I-O DB-ERROS.
           IF WS-FS-DB-ERR = '35'
               OPEN OUTPUT DB-ERROS
               CLOSE DB-ERROS
               OPEN I-O DB-ERROS
           END-IF.

       2000-PROCESSA-CLIENTES.
           ADD 1 TO WS-TOTAL-LIDOS.

           IF FD-CLI-NOME = SPACES OR FD-CLI-NOME = LOW-VALUES
               MOVE 'ERRO: NOME OBRIGATORIO' TO WS-MENSAGEM-ERRO
               PERFORM 8000-GRAVAR-ERRO
           ELSE
               MOVE FD-CLI-ID TO DB-CLI-ID
               READ DB-CLIENTES
                   INVALID KEY
                       PERFORM 2100-INSERIR-CLIENTE
                   NOT INVALID KEY
                       PERFORM 2200-ATUALIZAR-CLIENTE
               END-READ
           END-IF.

           READ ARQ-CLIENTES
               AT END MOVE 'S' TO WS-EOF-CLIENTES
           END-READ.

       2100-INSERIR-CLIENTE.
           MOVE FD-CLI-NOME  TO DB-CLI-NOME.
           MOVE FD-CLI-SALDO TO DB-CLI-SALDO.
           MOVE '2026-06-16' TO DB-DT-ATUALIZ.

           WRITE REG-DB-CLIENTE
               INVALID KEY
                   MOVE 'ERRO AO INSERIR NO DB' TO WS-MENSAGEM-ERRO
                   PERFORM 8000-GRAVAR-ERRO
               NOT INVALID KEY
                   ADD 1 TO WS-TOTAL-PROC
           END-WRITE.

       2200-ATUALIZAR-CLIENTE.
           MOVE FD-CLI-NOME  TO DB-CLI-NOME.
           MOVE FD-CLI-SALDO TO DB-CLI-SALDO.
           MOVE '2026-06-16' TO DB-DT-ATUALIZ.

           REWRITE REG-DB-CLIENTE
               INVALID KEY
                   MOVE 'ERRO AO ATUALIZAR DB' TO WS-MENSAGEM-ERRO
                   PERFORM 8000-GRAVAR-ERRO
               NOT INVALID KEY
                   ADD 1 TO WS-TOTAL-PROC
           END-REWRITE.

       3000-PROCESSA-TRANSACOES.
           ADD 1 TO WS-TOTAL-LIDOS.

           IF FD-TRX-VALOR <= ZERO
               MOVE 'ERRO: VALOR ZERADO' TO WS-MENSAGEM-ERRO
               PERFORM 8000-GRAVAR-ERRO
               GO TO 3000-FIM.

           IF FD-TRX-TIPO NOT = 'D' AND FD-TRX-TIPO NOT = 'C'
               MOVE 'ERRO: TIPO INVALIDO' TO WS-MENSAGEM-ERRO
               PERFORM 8000-GRAVAR-ERRO
               GO TO 3000-FIM.

           MOVE FD-TRX-CLI-ID TO DB-CLI-ID.
           READ DB-CLIENTES
               INVALID KEY
                   MOVE 'ERRO: CLIENTE INEXISTENTE' TO WS-MENSAGEM-ERRO
                   PERFORM 8000-GRAVAR-ERRO
                   GO TO 3000-FIM
           END-READ.

           IF FD-TRX-TIPO = 'D'
               COMPUTE WS-NOVO-SALDO = DB-CLI-SALDO - FD-TRX-VALOR
               IF WS-NOVO-SALDO < ZERO
                   MOVE 'ERRO: SALDO INSUFICIENTE' TO WS-MENSAGEM-ERRO
                   PERFORM 8000-GRAVAR-ERRO
                   GO TO 3000-FIM
               END-IF
           ELSE
               COMPUTE WS-NOVO-SALDO = DB-CLI-SALDO + FD-TRX-VALOR
           END-IF.

           MOVE WS-NOVO-SALDO TO DB-CLI-SALDO.
           REWRITE REG-DB-CLIENTE
               INVALID KEY
                   MOVE 'ERRO FATAL UPDATE SALDO' TO WS-MENSAGEM-ERRO
                   PERFORM 8000-GRAVAR-ERRO
               NOT INVALID KEY
                   ADD 1 TO WS-TOTAL-PROC
           END-REWRITE.

       3000-FIM.
           READ ARQ-TRANSACOES AT END MOVE 'S' TO WS-EOF-TRANS END-READ.

       8000-GRAVAR-ERRO.

           MOVE WS-MENSAGEM-ERRO TO REG-LOG.
           WRITE REG-LOG.
           ADD 1 TO WS-TOTAL-ERROS.

           MOVE WS-ID-ERRO-SEQ TO DB-ERR-ID.
           MOVE FD-TRX-CLI-ID TO DB-ERR-CLI-ID.
           MOVE WS-MENSAGEM-ERRO TO DB-ERR-DESC.
           WRITE REG-DB-ERRO END-WRITE.
           ADD 1 TO WS-ID-ERRO-SEQ.

       4000-FINALIZAR-PROGRAMA.
           DISPLAY "=======================================".
           DISPLAY "       RELATORIO DE PROCESSAMENTO      ".
           DISPLAY "=======================================".
           DISPLAY "TOTAL REGISTROS LIDOS : " WS-TOTAL-LIDOS.
           DISPLAY "TOTAL PROCESSADOS OK  : " WS-TOTAL-PROC.
           DISPLAY "TOTAL COM ERRO        : " WS-TOTAL-ERROS.
           DISPLAY "=======================================".

           CLOSE ARQ-CLIENTES
                 ARQ-TRANSACOES
                 ARQ-LOGS
                 DB-CLIENTES
                 DB-ERROS.

           DISPLAY " ".
           DISPLAY "PRESSIONE ENTER PARA FINALIZAR O PROGRAMA...".
           ACCEPT WS-PAUSA.
