# os encodings são marcados explicitamente, para que os textos não mudem de
# significado conforme o idioma da sessão que roda os testes
marca_encoding <- function(x, encoding) {
  Encoding(x) <- encoding
  x
}

# texto em Latin-1 lido como se fosse UTF-8. sem a checagem, a maioria dos textos
# assim derruba a sessão do R. este, como os demais textos deste arquivo, só dá
# resultado errado, então uma regressão aparece como falha do teste
texto_invalido <- marca_encoding("S\xe3o Paulo", "UTF-8")

campos <- c(
  padronizar_logradouros = "logradouro",
  padronizar_bairros = "bairro",
  padronizar_municipios = "municipio",
  padronizar_estados = "estado",
  padronizar_numeros = "numero",
  padronizar_complementos = "complemento",
  padronizar_tipos_de_logradouro = "tipo_de_logradouro",
  padronizar_ceps = "cep"
)

captura_erro <- function(expr) {
  expect_error(expr, class = "erro_endbr_texto_nao_utf8")
}

expect_mensagem <- function(erro, campo, indices) {
  mensagem <- gsub("\\s+", " ", cli::ansi_strip(conditionMessage(erro)))
  expect_match(mensagem, paste0("O campo \"", campo, "\" tem"), fixed = TRUE)
  expect_match(mensagem, paste0(": ", indices, "."), fixed = TRUE)
}

test_that("texto invalido da erro em todas as funcoes", {
  for (funcao in names(campos)) {
    padroniza <- getExportedValue("enderecobr", funcao)

    # o valor repetido garante que os índices são os do vetor do usuário também
    # nos campos deduplicados
    erro <- captura_erro(
      padroniza(c("1", texto_invalido, NA, "1", texto_invalido))
    )
    expect_mensagem(erro, campos[[funcao]], "2 e 5")
  }
})

test_that("Latin-1 marcado como tal da o mesmo resultado que UTF-8", {
  # letra maiúscula acentuada seguida de espaço inseparável, º ou ª: em
  # Latin-1, os bytes desses pares também são válidos em UTF-8
  utf8 <- c(
    "S\u00e3o Paulo",
    "MACEI\u00d3\u00a0",
    "RUA JOS\u00c9\u00a0DA SILVA",
    "P\u00c7\u00aa CENTRAL",
    "N\u00ba 10",
    "JOS\u00c9\u00ba",
    NA,
    ""
  )
  latin1 <- iconv(utf8, "UTF-8", "latin1")
  expect_equal(unique(Encoding(latin1[1:6])), "latin1")

  for (funcao in setdiff(names(campos), "padronizar_ceps")) {
    padroniza <- getExportedValue("enderecobr", funcao)
    expect_identical(padroniza(latin1), padroniza(utf8), info = funcao)
  }

  expect_equal(
    padronizar_bairros(latin1[1:3]),
    c("SAO PAULO", "MACEIO", "RUA JOSE DA SILVA")
  )
  expect_equal(padronizar_municipios(latin1[2]), "MACEIO")
  expect_equal(
    padronizar_ceps(marca_encoding("22290-140\xa0", "latin1")),
    "22290-140"
  )
})

test_that("da certo em sessao sem idioma definido", {
  # LC_ALL=C é comum em tarefas agendadas e containers
  idioma <- Sys.getlocale("LC_CTYPE")
  on.exit(Sys.setlocale("LC_CTYPE", idioma), add = TRUE)
  Sys.setlocale("LC_CTYPE", "C")

  sem_marca <- marca_encoding("S\xc3\xa3o Paulo", "unknown")
  latin1 <- marca_encoding("S\xe3o Paulo", "latin1")

  bairros <- padronizar_bairros(c(sem_marca, latin1))
  logradouros <- padronizar_logradouros(c(sem_marca, latin1))
  erro <- tryCatch(padronizar_bairros(texto_invalido), error = class)

  Sys.setlocale("LC_CTYPE", idioma)

  expect_equal(bairros, c("SAO PAULO", "SAO PAULO"))
  expect_equal(logradouros, c("SAO PAULO", "SAO PAULO"))
  expect_equal(erro[1], "erro_endbr_texto_nao_utf8")
})

test_that("erro aponta para a funcao que o usuario chamou", {
  enderecos <- data.frame(
    logradouro = c("Rua A", texto_invalido),
    numero = "1",
    bairro = c("Centro", texto_invalido)
  )
  campo_bairro <- correspondencia_campos(bairro = "bairro")
  `%>%` <- stringr::`%>%`

  funcao_no_erro <- function(expr) rlang::call_name(captura_erro(expr)$call)

  expect_equal(
    funcao_no_erro(padronizar_enderecos(enderecos, campo_bairro)),
    "padronizar_enderecos"
  )
  expect_equal(
    funcao_no_erro(enderecos %>% padronizar_enderecos(campo_bairro)),
    "padronizar_enderecos"
  )
  expect_equal(
    funcao_no_erro(texto_invalido %>% padronizar_bairros()),
    "padronizar_bairros"
  )
  expect_equal(
    funcao_no_erro(
      data.table::as.data.table(enderecos)[,
        list(padronizar_bairros(bairro)),
        by = "numero"
      ]
    ),
    "padronizar_bairros"
  )

  # caminhos que passam pela padronização de logradouros completos
  erro <- captura_erro(
    padronizar_logradouros_completos(
      enderecos,
      correspondencia_logradouro(
        nome_do_logradouro = "logradouro",
        numero = "numero"
      )
    )
  )
  expect_equal(rlang::call_name(erro$call), "padronizar_logradouros_completos")
  expect_mensagem(erro, "logradouro", "2")

  erro <- captura_erro(
    padronizar_enderecos(
      enderecos,
      correspondencia_campos(logradouro = "logradouro", numero = "numero"),
      combinar_logradouro = TRUE
    )
  )
  expect_equal(rlang::call_name(erro$call), "padronizar_enderecos")
  expect_mensagem(erro, "logradouro", "2")
})

test_that("os comandos sugeridos na mensagem corrigem o texto", {
  dados <- data.frame(
    coluna = c(texto_invalido, "S\u00e3o Jos\u00e9", NA, "Centro")
  )
  erro <- captura_erro(padronizar_bairros(dados$coluna))

  comandos <- erro$body[names(erro$body) == " "]
  expect_length(comandos, 2)
  eval(parse(text = cli::ansi_strip(comandos)))

  expect_equal(
    padronizar_bairros(dados$coluna),
    c("SAO PAULO", "SAO JOSE", NA, "CENTRO")
  )
})

test_that("mensagem de erro", {
  bairros <- rep(c("Centro", texto_invalido), 10)

  expect_snapshot(
    padronizar_bairros(bairros[1:2]),
    error = TRUE,
    cnd_class = TRUE
  )
  expect_snapshot(
    padronizar_bairros(bairros),
    error = TRUE,
    cnd_class = TRUE
  )
})
