       IDENTIFICATION DIVISION.
       PROGRAM-ID. SISTEMA-BANCARIO-DB2.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ARQ-CLIENTES   ASSIGN TO 'CLIENTES.TXT'
                  ORGANIZATION IS LINE SEQUENTIAL.
           SELECT ARQ-TRANSACOES ASSIGN TO 'TRANSACOES.TXT'
                  ORGANIZATION IS LINE SEQUENTIAL.
           SELECT ARQ-LOGS       ASSIGN TO 'ERROS.TXT'
                  ORGANIZATION IS LINE SEQUENTIAL.

       DATA DIVISION.
       FILE SECTION.
       FD  ARQ-CLIENTES.
       01  REG-CLIENTE.
           05 FD-CLI-ID          PIC 9(05).
           05 FD-CLI-NOME        PIC X(15).
           05 FD-CLI-SALDO       PIC 9(09).

       FD  ARQ-TRANSACOES.
       01  REG-TRANSACAO.
           05 FD-TRX-CLI-ID      PIC 9(05).
           05 FD-TRX-ID          PIC 9(05).
           05 FD-TRX-TIPO        PIC X(01).
           05 FD-TRX-VALOR       PIC 9(09).

       FD  ARQ-LOGS.
       01  REG-LOG              PIC X(100).

       WORKING-STORAGE SECTION.

           EXEC SQL BEGIN DECLARE SECTION END-EXEC.
       01  DB-CLIENTE.
           05 DB-CLI-ID         PIC S9(09) COMP.
           05 DB-CLI-NOME       PIC X(30).
           05 DB-CLI-SALDO      PIC S9(09) COMP-3.
           05 DB-DT-ATUALIZ     PIC X(10).

       01  DB-TRANSACAO.
           05 DB-TRX-ID         PIC S9(09) COMP.
           05 DB-TRX-CLI-ID     PIC S9(09) COMP.
           05 DB-TRX-TIPO       PIC X(01).
           05 DB-TRX-VALOR      PIC S9(09) COMP-3.
           05 DB-DT-PROC        PIC X(10).

       01  DB-ERRO.
           05 DB-ERR-CLI-ID     PIC S9(09) COMP.
           05 DB-ERR-DESC       PIC X(100).
           EXEC SQL END DECLARE SECTION END-EXEC.

           EXEC SQL INCLUDE SQLCA END-EXEC.

       01  WS-CONTADORES.
           05 WS-TOTAL-LIDOS    PIC 9(05) VALUE ZEROS.
           05 WS-TOTAL-PROC     PIC 9(05) VALUE ZEROS.
           05 WS-TOTAL-ERRO     PIC 9(05) VALUE ZEROS.
           05 WS-QTD-COMMIT     PIC 9(03) VALUE ZEROS.

       01  WS-FLAGS.
           05 WS-EOF-CLIENTES   PIC X(01) VALUE 'N'.
           05 WS-EOF-TRANS      PIC X(01) VALUE 'N'.
           05 WS-CLI-EXISTE     PIC X(01) VALUE 'N'.

       01  WS-VARIAVEIS-AUXILIARES.
           05 WS-NOVO-SALDO     PIC S9(09).
           05 WS-MENSAGEM-ERRO  PIC X(50).

       PROCEDURE DIVISION.

       1000-PRINCIPAL.
           PERFORM 1100-ABRIR-ARQUIVOS.

           READ ARQ-CLIENTES AT END MOVE 'S' TO WS-EOF-CLIENTES
           END-READ.
           PERFORM 2000-PROCESSA-CLIENTES THRU 2000-FIM
              UNTIL WS-EOF-CLIENTES = 'S'.

           READ ARQ-TRANSACOES AT END MOVE 'S' TO WS-EOF-TRANS
           END-READ.
           PERFORM 3000-PROCESSA-TRANSACOES THRU 3000-FIM
              UNTIL WS-EOF-TRANS = 'S'.

           PERFORM 4000-FINALIZAR-PROGRAMA.
           STOP RUN.

       1100-ABRIR-ARQUIVOS.
           OPEN INPUT  ARQ-CLIENTES
                INPUT  ARQ-TRANSACOES
                OUTPUT ARQ-LOGS.

       2000-PROCESSA-CLIENTES.
           ADD 1 TO WS-TOTAL-LIDOS.

           IF FD-CLI-NOME = SPACES OR FD-CLI-NOME = LOW-VALUES
              MOVE 'ERRO: NOME OBRIGATORIO' TO WS-MENSAGEM-ERRO
              PERFORM 8000-GRAVAR-ERRO
           ELSE
              MOVE FD-CLI-ID TO DB-CLI-ID

              EXEC SQL
                 SELECT CLI_ID, CLI_SALDO
                 INTO :DB-CLI-ID, :DB-CLI-SALDO
                 FROM CLIENTES
                 WHERE CLI_ID = :DB-CLI-ID
              END-EXEC

              IF SQLCODE = 100
                 PERFORM 2100-INSERIR-CLIENTE
              ELSE
                 IF SQLCODE = 0
                    PERFORM 2200-ATUALIZAR-CLIENTE
                 ELSE
                    MOVE 'ERRO DB2 AO BUSCAR CLIENTE'
                    TO WS-MENSAGEM-ERRO
                    PERFORM 8000-GRAVAR-ERRO
                 END-IF
              END-IF
           END-IF.

       2000-FIM.
           READ ARQ-CLIENTES AT END MOVE 'S' TO WS-EOF-CLIENTES
           END-READ.

       2100-INSERIR-CLIENTE.
           MOVE FD-CLI-NOME  TO DB-CLI-NOME.
           MOVE FD-CLI-SALDO TO DB-CLI-SALDO.
           MOVE '2026-06-17' TO DB-DT-ATUALIZ.

           EXEC SQL
              INSERT INTO CLIENTES (CLI_ID, CLI_NOME, CLI_SALDO,
                                    DT_ATUALIZACAO)
              VALUES (:DB-CLI-ID, :DB-CLI-NOME, :DB-CLI-SALDO,
                      :DB-DT-ATUALIZ)
           END-EXEC.

           IF SQLCODE NOT = 0
              MOVE 'ERRO DB2 INSERT CLIENTE' TO WS-MENSAGEM-ERRO
              PERFORM 8000-GRAVAR-ERRO
           ELSE
              ADD 1 TO WS-TOTAL-PROC
              PERFORM 5000-CONTROLE-COMMIT
           END-IF.

       2200-ATUALIZAR-CLIENTE.
           MOVE FD-CLI-NOME  TO DB-CLI-NOME.
           MOVE '2026-06-17' TO DB-DT-ATUALIZ.

           EXEC SQL
              UPDATE CLIENTES
              SET CLI_NOME = :DB-CLI-NOME,
                  DT_ATUALIZACAO = :DB-DT-ATUALIZ
              WHERE CLI_ID = :DB-CLI-ID
           END-EXEC.

           IF SQLCODE NOT = 0
              MOVE 'ERRO DB2 UPDATE CLIENTE' TO WS-MENSAGEM-ERRO
              PERFORM 8000-GRAVAR-ERRO
           ELSE
              ADD 1 TO WS-TOTAL-PROC
              PERFORM 5000-CONTROLE-COMMIT
           END-IF.

       3000-PROCESSA-TRANSACOES.
           ADD 1 TO WS-TOTAL-LIDOS.
           MOVE FD-TRX-CLI-ID TO DB-CLI-ID.

           EXEC SQL
              SELECT CLI_ID, CLI_SALDO
              INTO :DB-CLI-ID, :DB-CLI-SALDO
              FROM CLIENTES
              WHERE CLI_ID = :DB-CLI-ID
           END-EXEC.

           IF SQLCODE = 100
              MOVE 'ERRO: CLIENTE INEXISTENTE' TO WS-MENSAGEM-ERRO
              PERFORM 8000-GRAVAR-ERRO
              GO TO 3000-FIM
           END-IF.

           IF FD-TRX-VALOR <= 0
              MOVE 'ERRO: VALOR ZERADO OU NEGATIVO' TO WS-MENSAGEM-ERRO
              PERFORM 8000-GRAVAR-ERRO
              GO TO 3000-FIM
           END-IF.

           IF FD-TRX-TIPO = 'C'
              COMPUTE WS-NOVO-SALDO = DB-CLI-SALDO + FD-TRX-VALOR
           ELSE
              IF FD-TRX-TIPO = 'D'
                 IF DB-CLI-SALDO < FD-TRX-VALOR
                    MOVE 'ERRO: SALDO INSUFICIENTE' TO WS-MENSAGEM-ERRO
                    PERFORM 8000-GRAVAR-ERRO
                    GO TO 3000-FIM
                 ELSE
                    COMPUTE WS-NOVO-SALDO = DB-CLI-SALDO - FD-TRX-VALOR
                 END-IF
              ELSE
                 MOVE 'ERRO: TIPO DE TRANSACAO INVALIDO'
                 TO WS-MENSAGEM-ERRO
                 PERFORM 8000-GRAVAR-ERRO
                 GO TO 3000-FIM
              END-IF
           END-IF.

           MOVE WS-NOVO-SALDO TO DB-CLI-SALDO.
           PERFORM 3100-ATUALIZA-DB-TRANSACAO.

       3000-FIM.
           READ ARQ-TRANSACOES AT END MOVE 'S' TO WS-EOF-TRANS
           END-READ.

       3100-ATUALIZA-DB-TRANSACAO.
           MOVE FD-TRX-ID    TO DB-TRX-ID.
           MOVE FD-TRX-TIPO  TO DB-TRX-TIPO.
           MOVE FD-TRX-VALOR TO DB-TRX-VALOR.
           MOVE '2026-06-17' TO DB-DT-PROC.

           EXEC SQL
              INSERT INTO TRANSACOES (TRX_ID, CLI_ID, TRX_TIPO,
                                      TRX_VALOR, DT_PROCESSAMENTO)
              VALUES (:DB-TRX-ID, :DB-CLI-ID, :DB-TRX-TIPO,
                      :DB-TRX-VALOR, :DB-DT-PROC)
           END-EXEC.

           IF SQLCODE = 0
              EXEC SQL
                 UPDATE CLIENTES
                 SET CLI_SALDO = :DB-CLI-SALDO
                 WHERE CLI_ID = :DB-CLI-ID
              END-EXEC

              IF SQLCODE = 0
                 ADD 1 TO WS-TOTAL-PROC
                 PERFORM 5000-CONTROLE-COMMIT
              ELSE
                 EXEC SQL ROLLBACK END-EXEC
                 MOVE 'ERRO DB2 AO ATUALIZAR SALDO' TO WS-MENSAGEM-ERRO
                 PERFORM 8000-GRAVAR-ERRO
              END-IF
           ELSE
              EXEC SQL ROLLBACK END-EXEC
              MOVE 'ERRO DB2 AO INSERIR TRANSACAO' TO WS-MENSAGEM-ERRO
              PERFORM 8000-GRAVAR-ERRO
           END-IF.

       5000-CONTROLE-COMMIT.
           ADD 1 TO WS-QTD-COMMIT.
           IF WS-QTD-COMMIT = 100
              EXEC SQL COMMIT END-EXEC
              MOVE ZEROS TO WS-QTD-COMMIT
           END-IF.

       8000-GRAVAR-ERRO.
           ADD 1 TO WS-TOTAL-ERRO.

           STRING 'CLI: ' DB-CLI-ID ' - ' WS-MENSAGEM-ERRO
                  DELIMITED BY SIZE INTO REG-LOG.
           WRITE REG-LOG.

           MOVE DB-CLI-ID        TO DB-ERR-CLI-ID.
           MOVE WS-MENSAGEM-ERRO TO DB-ERR-DESC.

           EXEC SQL
              INSERT INTO ERROS_PROCESSAMENTO (CLI_ID, DESCRICAO_ERRO,
                                               DT_OCORRENCIA)
              VALUES (:DB-ERR-CLI-ID, :DB-ERR-DESC, CURRENT TIMESTAMP)
           END-EXEC.

       4000-FINALIZAR-PROGRAMA.
           EXEC SQL COMMIT END-EXEC.

           CLOSE ARQ-CLIENTES
                 ARQ-TRANSACOES
                 ARQ-LOGS.

           DISPLAY "=============================================".
           DISPLAY "         RELATORIO DE PROCESSAMENTO DB2      ".
           DISPLAY "=============================================".
           DISPLAY "TOTAL REGISTROS LIDOS : " WS-TOTAL-LIDOS.
           DISPLAY "TOTAL PROCESSADOS OK  : " WS-TOTAL-PROC.
           DISPLAY "TOTAL COM ERRO        : " WS-TOTAL-ERRO.
           DISPLAY "=============================================".
