# mensagem de erro

    Code
      padronizar_bairros(bairros[1:2])
    Condition <erro_endbr_texto_nao_utf8>
      Error in `padronizar_bairros()`:
      ! O campo "bairro" tem 1 texto com acentos ilegíveis (não está em UTF-8). Índice: 2.
      i Em geral, isso acontece quando um arquivo em Latin-1 é lido como UTF-8. Para corrigir, rode em cada coluna de texto, trocando dados$coluna pelo nome da sua tabela e da coluna:
        ruim <- !validUTF8(dados$coluna)
        dados$coluna[ruim] <- iconv(dados$coluna[ruim], "latin1", "UTF-8")
      i Depois, confira se os acentos ficaram certos: unique(dados$coluna[ruim])

---

    Code
      padronizar_bairros(bairros)
    Condition <erro_endbr_texto_nao_utf8>
      Error in `padronizar_bairros()`:
      ! O campo "bairro" tem 10 textos com acentos ilegíveis (não estão em UTF-8). Índices: 2, 4, 6, ..., 18 e 20.
      i Em geral, isso acontece quando um arquivo em Latin-1 é lido como UTF-8. Para corrigir, rode em cada coluna de texto, trocando dados$coluna pelo nome da sua tabela e da coluna:
        ruim <- !validUTF8(dados$coluna)
        dados$coluna[ruim] <- iconv(dados$coluna[ruim], "latin1", "UTF-8")
      i Depois, confira se os acentos ficaram certos: unique(dados$coluna[ruim])

