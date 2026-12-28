# Garantia de texto em UTF-8 antes da fronteira R <-> Rust
#
# O lado Rust lê os bytes de cada texto supondo que são UTF-8. Texto inválido
# derruba a sessão do R, vira NA ou perde letras, conforme o conteúdo. Por isso
# toda função que passa texto do usuário a um `*_rs()` deve usar garante_utf8().
#
# - texto cujo encoding o R conhece (marcado como "latin1") é convertido;
# - texto inválido, de encoding desconhecido, gera erro. Não supomos que seja
#   Latin-1: quando a suposição está errada, o resultado é um texto válido, mas
#   com letras trocadas, que nenhuma checagem posterior perceberia.
#
# Nos campos deduplicados (ver R/deduplicacao.R), `x` tem só os valores
# distintos, e `indices` leva cada um de volta às linhas do vetor do usuário.
garante_utf8 <- function(x, campo, indices = seq_along(x)) {
  if (Sys.getlocale("LC_CTYPE") %in% c("C", "POSIX")) {
    # sem idioma definido, a enc2utf8() estraga o texto em UTF-8 que não tem
    # marca de encoding, então só convertemos o que está marcado como Latin-1
    latin1 <- Encoding(x) == "latin1"
    x[latin1] <- enc2utf8(x[latin1])
  } else {
    x <- enc2utf8(x)
  }

  invalidos <- which(!validUTF8(x))

  if (length(invalidos) > 0) {
    erro_texto_nao_utf8(which(indices %in% invalidos), campo)
  }

  x
}

erro_texto_nao_utf8 <- function(invalidos, campo) {
  n <- length(invalidos)

  # a mensagem só mostra os quatro primeiros e os dois últimos índices, e
  # formatar milhões deles é lento
  if (n > 6) invalidos <- invalidos[c(1:4, n - 1, n)]

  lista_indices <- cli::cli_vec(
    as.character(invalidos),
    list("vec-trunc" = 5, "vec-last" = " e ", "vec-sep2" = " e ")
  )

  erro_endbr(
    c(
      paste0(
        "O campo {.val {campo}} tem {n} texto{?s} com acentos ileg\u00edveis ",
        "(n\u00e3o est{?\u00e1/\u00e3o} em UTF-8). ",
        "\u00cdndice{?s}: {lista_indices}."
      ),
      "i" = paste0(
        "Em geral, isso acontece quando um arquivo em Latin-1 \u00e9 lido ",
        "como UTF-8. Para corrigir, rode em cada coluna de texto, trocando ",
        "dados$coluna pelo nome da sua tabela e da coluna:"
      ),
      " " = "ruim <- !validUTF8(dados$coluna)",
      " " = paste0(
        "dados$coluna[ruim] <- ",
        "iconv(dados$coluna[ruim], \"latin1\", \"UTF-8\")"
      ),
      "i" = paste0(
        "Depois, confira se os acentos ficaram certos: ",
        "unique(dados$coluna[ruim])"
      )
    ),
    call = funcao_do_usuario(),
    .envir = environment()
  )
}

# As funções de padronização podem ser chamadas pelo usuário ou por outra função
# do pacote, como a padronizar_enderecos(). O erro deve apontar para a função que
# o usuário chamou, que é a primeira função do pacote na pilha de chamadas.
funcao_do_usuario <- function() {
  pacote <- parent.env(environment())

  for (quadro in sys.frames()) {
    if (identical(parent.env(quadro), pacote)) return(quadro)
  }
}
