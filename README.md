# 🏦 Processamento de Transações Bancárias COBOL

Projeto desenvolvido em COBOL focado no processamento diário (batch) de transações financeiras (débito e crédito). O sistema realiza a leitura de arquivos sequenciais de entrada, aplica regras de negócio corporativas e gerencia a persistência e atualização de dados estruturados em um banco de dados relacional (DB2).

## 🧠 Arquitetura da Solução

Para garantir que o projeto pudesse ser executado e testado localmente, sem perder o rigor técnico exigido por um ambiente Mainframe real, a solução foi desenhada em duas frentes complementares:

* **A Implementação Oficial (DB2):** O arquivo `OFICIAL.cbl` contém a sintaxe nativa para o ambiente de produção. É nele que ocorre a verdadeira integração com o banco de dados, utilizando *Host Variables*, comunicação via `SQLCA` e controle transacional rígido com `COMMIT` e `ROLLBACK` baseados na leitura do `SQLCODE`.
* **O Simulador de Execução (Local):** Como compiladores convencionais não interpretam a instrução `EXEC SQL` nativamente, o arquivo `SIMULADOR.cbl` foi criado para espelhar 100% da regra de negócio. Ele substitui temporariamente o banco por arquivos sequenciais, permitindo a execução física do código, a validação da lógica financeira e a emissão dos relatórios sem depender de um servidor de banco ativo.

## 📌 Funcionalidades

* **Processamento Batch:** Leitura automatizada de arquivos sequenciais de clientes e transações diárias (`.TXT`).
* **Sincronização de Dados (Upsert):** Inserção de novos clientes (`INSERT`) ou atualização de saldo e dados de clientes existentes (`UPDATE`) no DB2.
* **Validação de Negócio:** * Aprovação automática de depósitos.
  * Bloqueio de saques por saldo insuficiente.
  * Rejeição de transações inválidas (valores zerados, clientes inexistentes ou códigos desconhecidos).
* **Controle Transacional (ACID):** Efetivação de transações em blocos (`COMMIT` a cada 100 registros) e reversão automática (`ROLLBACK`) em caso de falha no banco de dados.
* **Auditoria de Falhas:** Gravação dupla de erros operacionais (salvos no log físico `ERROS.TXT` e na tabela `ERROS_PROCESSAMENTO`).
* **Relatório Estatístico:** Emissão de painel consolidado no terminal detalhando totais de registros lidos, processados com sucesso e rejeitados.

## 📄 Estrutura de Dados

**Arquivos de Entrada (.TXT)**
* **CLIENTES (29 posições):** ID Cliente (5), Nome (15), Saldo (9).
* **TRANSACOES (20 posições):** ID Cliente (5), ID Transação (5), Tipo C/D (1), Valor (9).

**Tabelas do Banco (DB2)**
* **CLIENTES:** `CLI_ID` (PK), `CLI_NOME`, `CLI_SALDO`, `DT_ATUALIZACAO`
* **TRANSACOES:** `TRX_ID` (PK), `CLI_ID` (FK), `TRX_TIPO`, `TRX_VALOR`, `DT_PROCESSAMENTO`
* **ERROS_PROCESSAMENTO:** `ID_ERRO` (PK), `CLI_ID`, `DESCRICAO_ERRO`, `DT_OCORRENCIA`
  
## 🛠️ Tecnologias Utilizadas

- **COBOL:** Linguagem principal para estruturação da lógica procedural BATCH.
- **DB2 (SQL Embutido):** Banco de dados relacional (simulado na estruturação lógica do código oficial).
- **GnuCOBOL / OpenCobolIDE:** Compilador e ambiente de desenvolvimento utilizados para execução local e validação do simulador.

## 📂 Estrutura do Projeto

```text
├── bin
│   ├── CLIENTES.txt         
│   ├── TRANSACOES.txt       
│   ├── ERROS.TXT            
│   ├── DB-CLIENTES.DAT      
│   ├── DB-ERROS.DAT         
│   └── SIMULADOR.exe        
│
├── cobol
│   ├── OFICIAL.cbl          
│   └── SIMULADOR.cbl        
│
├── docs
│   ├── execucao.png
│   └── dados_Transacoes.png   
│
├── .gitignore               
└── README.md                
```

## ▶️ Execução (Ambiente Local)

Como a versão `OFICIAL.cbl` depende de um servidor DB2 e pré-compilador, a validação lógica do projeto deve ser feita executando o arquivo `SIMULADOR.cbl`.

### 1. Preparação
Certifique-se de que os arquivos de entrada (`CLIENTES.TXT` e `TRANSACOES.TXT`) estejam localizados dentro da pasta `bin`.

### 2. Compilação e Processamento
Utilize o GnuCOBOL ou o OpenCobolIDE para compilar e rodar o simulador:

```bash
# Compilando o código
cobc -x ../cobol/SIMULADOR.cbl -o bin/SIMULADOR.exe

# Executando o processamento batch
./bin/SIMULADOR.exe
```

## 📊 Resultado Obtido

O programa realiza a leitura completa dos arquivos, aplica o motor de validações financeiras, simula a persistência dos dados e trava a tela ao final para exibição do painel estatístico. Qualquer anomalia é direcionada fisicamente para o arquivo `ERROS.TXT`.

**Exemplo da saída gerada no terminal:**

```text
=============================================
         RELATORIO DE PROCESSAMENTO
=============================================
TOTAL REGISTROS LIDOS : 00006
TOTAL PROCESSADOS OK  : 00006
TOTAL COM ERRO        : 00000
=============================================
PRESSIONE ENTER PARA FINALIZAR O PROGRAMA...
```

## 📚 Conceitos Praticados

* **Integração COBOL e DB2:** Uso de `EXEC SQL`, *Host Variables* e `SQLCA`.
* **Controle Transacional (ACID):** Aplicação prática de `COMMIT` e `ROLLBACK`.
* **Tratamento de Exceções:** Validação de sucesso e erro via `SQLCODE`.
* **Simulação de Ambiente:** Adaptação da lógica de banco de dados para execução local.
* **Processamento Batch:** Manipulação e consolidação automatizada de lotes.

## 👩‍💻 Autora

Juliana do Prado Fernandes