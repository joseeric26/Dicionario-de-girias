"use strict";

const ENDERECO_CONTRIBUICOES = "api/contribuicoes";

const repositorio = {
  async consultar(pesquisa, { exata, signal }) {
    const parametros = new URLSearchParams({ q: pesquisa, exata });
    const resposta = await fetch(`${ENDERECO_CONTRIBUICOES}?${parametros}`, { signal, cache: "no-store" });
    if (!resposta.ok) throw new Error(`Consulta falhou com status ${resposta.status}`);
    return resposta.json();
  },

  async publicar(giria, significado) {
    const resposta = await fetch(ENDERECO_CONTRIBUICOES, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ giria, significado }),
    });
    if (!resposta.ok) throw new Error(`Publicação falhou com status ${resposta.status}`);
    return resposta.json();
  },
};

const formatoData = new Intl.DateTimeFormat("pt-BR", {
  day: "2-digit",
  month: "2-digit",
  year: "numeric",
});

function criarCartao({ giria, significado, publicadoEm }) {
  const item = document.createElement("li");
  const artigo = document.createElement("article");
  const cabecalho = document.createElement("div");
  const titulo = document.createElement("h3");
  const data = document.createElement("time");
  const texto = document.createElement("p");

  item.className = "card";
  cabecalho.className = "card-heading";
  titulo.textContent = giria;
  data.dateTime = publicadoEm;
  data.textContent = formatoData.format(new Date(publicadoEm));
  texto.textContent = significado;

  cabecalho.append(titulo, data);
  artigo.append(cabecalho, texto);
  item.append(artigo);
  return item;
}

function iniciarInterface() {
  const pesquisa = document.getElementById("pesquisa");
  const limpar = document.getElementById("limpar");
  const titulo = document.getElementById("titulo-resultados");
  const quantidade = document.getElementById("quantidade");
  const lista = document.getElementById("contribuicoes");
  const semResultados = document.getElementById("sem-resultados");
  const confirmacao = document.getElementById("confirmacao");
  const erroConsulta = document.getElementById("erro-consulta");
  const dialogo = document.getElementById("formulario-dialogo");
  const formulario = document.getElementById("formulario");
  const giria = document.getElementById("giria");
  const significado = document.getElementById("significado");
  const erroPublicacao = document.getElementById("erro-publicacao");
  const publicar = document.getElementById("publicar");
  const fechar = document.getElementById("fechar");
  let buscaExata = false;
  let consultaAtual;

  async function atualizarResultados(contribuicaoPublicada) {
    consultaAtual?.abort();
    consultaAtual = new AbortController();
    const { signal } = consultaAtual;
    const termo = pesquisa.value.trim();
    limpar.hidden = pesquisa.value.length === 0;
    titulo.textContent = termo ? `Resultados para “${termo}”` : "Contribuições recentes";
    erroConsulta.textContent = "";
    quantidade.textContent = "Carregando contribuições…";
    semResultados.hidden = true;
    lista.replaceChildren();

    try {
      const resultados = await repositorio.consultar(termo, { exata: buscaExata, signal });
      if (signal.aborted) return;
      const total = resultados.length;
      quantidade.textContent = total === 1 ? "1 contribuição" : `${total} contribuições`;
      lista.replaceChildren(...resultados.map(criarCartao));
      semResultados.hidden = total > 0;
    } catch {
      if (signal.aborted) return;
      quantidade.textContent = "";
      if (contribuicaoPublicada) lista.replaceChildren(criarCartao(contribuicaoPublicada));
      erroConsulta.textContent = "Não foi possível carregar a lista de contribuições. Tente novamente.";
    }
  }

  function pesquisar() {
    buscaExata = false;
    confirmacao.textContent = "";
    atualizarResultados();
  }

  function definirErro(campo, mensagem = "") {
    document.getElementById(`erro-${campo.id}`).textContent = mensagem;
    if (mensagem) {
      campo.setAttribute("aria-invalid", "true");
    } else {
      campo.removeAttribute("aria-invalid");
    }
  }

  function abrirFormulario(termo = "") {
    formulario.reset();
    giria.value = termo;
    definirErro(giria);
    definirErro(significado);
    erroPublicacao.textContent = "";
    dialogo.showModal();
    (termo ? significado : giria).focus();
  }

  pesquisa.addEventListener("input", pesquisar);
  limpar.addEventListener("click", () => {
    pesquisa.value = "";
    pesquisar();
    pesquisa.focus();
  });
  document.getElementById("adicionar").addEventListener("click", () => abrirFormulario());
  document.getElementById("adicionar-pesquisa").addEventListener("click", () => abrirFormulario(pesquisa.value.trim()));
  fechar.addEventListener("click", () => dialogo.close());
  dialogo.addEventListener("cancel", (evento) => {
    if (publicar.disabled) evento.preventDefault();
  });

  for (const campo of [giria, significado]) {
    campo.addEventListener("input", () => {
      if (campo.value.trim()) definirErro(campo);
    });
  }

  formulario.addEventListener("submit", async (evento) => {
    evento.preventDefault();
    if (publicar.disabled) return;
    const nome = giria.value.trim();
    const definicao = significado.value.trim();
    erroPublicacao.textContent = "";
    definirErro(giria, nome ? "" : "Digite uma gíria.");
    definirErro(significado, definicao ? "" : "Digite um significado.");
    if (!nome || !definicao) {
      (nome ? significado : giria).focus();
      return;
    }

    publicar.disabled = true;
    fechar.disabled = true;
    giria.readOnly = true;
    significado.readOnly = true;
    formulario.setAttribute("aria-busy", "true");

    let contribuicao;
    try {
      contribuicao = await repositorio.publicar(nome, definicao);
    } catch {
      erroPublicacao.textContent = "Não foi possível confirmar a publicação. Confira a conexão com a API.";
      return;
    } finally {
      publicar.disabled = false;
      fechar.disabled = false;
      giria.readOnly = false;
      significado.readOnly = false;
      formulario.removeAttribute("aria-busy");
    }

    dialogo.close();
    pesquisa.value = contribuicao.giria;
    buscaExata = true;
    confirmacao.textContent = "Significado publicado!";
    atualizarResultados(contribuicao);
    titulo.focus();
  });

  atualizarResultados();
}

document.addEventListener("DOMContentLoaded", iniciarInterface);
