# Notely

Aplicativo de anotações para Android que funciona sem conexão com a internet. As notas, pastas e imagens ficam salvas apenas no próprio aparelho, sem cadastro nem conta.

Foi escrito em Flutter, usa um banco SQLite local (via Drift) para guardar os dados e um editor de texto rico (flutter_quill) para o conteúdo das notas. A interface está em português e o foco é ser direto: abrir, escrever, organizar.

## Funcionalidades

### Notas

- Criar notas com título (até 120 caracteres) e conteúdo em editor de texto formatado: negrito, itálico, sublinhado, tachado, título, lista com marcadores, lista numerada, citação e marca-texto.
- Inserir imagens da galeria do aparelho no corpo da nota e abrir links tocando neles.
- Editar notas existentes com salvamento automático: o conteúdo é gravado pouco depois da última alteração (cerca de 600 ms), ao sair do editor e ao colocar o app em segundo plano. Não existe botão "Salvar".
- Excluir e duplicar notas.
- Fixar notas no topo da listagem ("Fixar no topo") e marcar notas como favoritas (aba "Favoritos").
- Personalizar a cor da nota: "Padrão" ou uma das nove cores disponíveis (Vermelho, Laranja, Amarelo, Verde, Verde-água, Azul, Roxo, Rosa e Cinza). A cor vale para o cartão na listagem e para o fundo do editor.

### Pastas

- Criar pastas com nome, ícone e cor, e também subpastas (hierarquia de pastas).
- Editar pasta (nome, ícone e cor), mover pasta para outra pasta ou para a raiz e excluir pasta.
- Ao excluir uma pasta, o app avisa quantas subpastas e notas serão excluídas junto com ela.
- Mover notas entre pastas. Notas sem pasta aparecem na entrada "Sem pasta" da aba "Pastas".

### Busca e organização

- Busca por título e conteúdo, sem diferenciar maiúsculas nem acentos, com todos os termos digitados precisando aparecer na nota.
- Ordenação das listas configurável: "Editadas recentemente", "Editadas há mais tempo", "Criadas recentemente" e "Título (A–Z)". Notas fixadas aparecem sempre antes das demais.
- Na tela inicial, notas fixadas ficam na seção "Fixadas" e as demais em "Notas recentes" ou "Outras notas".

### Configurações

- Tema "Sistema", "Claro" ou "Escuro".
- Opção "Barra de formatação sempre visível": quando desligada, a barra de formatação aparece apenas enquanto o texto está em edição.
- "Imagens anexadas": contagem das imagens salvas pelas notas.
- "Limpar arquivos órfãos": remove imagens que não pertencem a nenhuma nota.

## Como baixar e instalar

O projeto não publica um APK pronto para download: o repositório no GitHub não possui releases nem pacotes. Para instalar o aplicativo é preciso gerar o APK a partir do código (veja [Executar o projeto localmente](#executar-o-projeto-localmente)) ou pedir o arquivo ao responsável pelo projeto.

Depois de gerar o build, o APK fica em:

```
build/app/outputs/flutter-apk/app-release.apk
```

### Requisitos

- Android 7.0 (API 24) ou superior. O APK é gerado com `minSdkVersion` 24 e `targetSdkVersion` 36.
- Espaço livre para instalar o aplicativo (o APK tem cerca de 63 MB).

### Instalação no aparelho

1. Copie o arquivo `app-release.apk` para o celular (por cabo USB, armazenamento em nuvem ou envio por mensagem).
2. Abra o arquivo pelo gerenciador de arquivos do aparelho (por exemplo, o app "Arquivos").
3. Se o Android bloquear a instalação por se tratar de um app de fora da Play Store, permita a instalação para o app que abriu o arquivo. O caminho costuma ser **Configurações > Apps > Acesso especial > Instalar apps desconhecidos** (os nomes podem variar conforme a marca e a versão do Android). Ative a permissão para o gerenciador de arquivos ou para o app de onde o APK foi aberto.
4. Toque em **Instalar** e, ao final, em **Abrir**.
5. Nas próximas vezes, o app aparece na lista de aplicativos com o nome **Notely**.

Observação: o build de release está configurado para ser assinado com a chave de debug do Android (`android/app/build.gradle.kts`). Isso funciona para uso pessoal e testes, mas não é adequado para publicar o app na Play Store.

## Como utilizar

O app tem quatro abas na barra inferior: **Início**, **Pastas**, **Favoritos** e **Configurações**.

### 1. Criar uma anotação

1. Na aba **Início**, toque em **Nova nota** (se ainda não houver notas, o botão **Criar nota** da tela vazia leva ao mesmo lugar).
2. Para já criar a nota dentro de uma pasta, vá em **Pastas**, abra a pasta e toque em **Nova nota**.
3. No editor, toque no campo **Título** e digite o título. Depois toque em **Comece a escrever...** e escreva o conteúdo.
4. Use a barra de formatação na parte de baixo: **Negrito**, **Itálico**, **Sublinhado**, **Tachado**, **Título (toque para alternar)**, **Lista com marcadores**, **Lista numerada**, **Citação**, **Marca-texto** e **Inserir imagem**.
5. Não é preciso salvar: a nota é gravada automaticamente depois de uma pequena pausa na digitação e também ao sair do editor. Uma nota nova só é criada se houver algo escrito no título ou no conteúdo.

### 2. Editar uma anotação

1. Toque em qualquer cartão de nota nas listagens (Início, Pastas, Favoritos ou resultado da busca) para abrir o editor.
2. Altere título ou conteúdo; as mudanças são salvas automaticamente.
3. No topo do editor ficam: o botão com o nome da pasta atual (ex.: **Sem pasta**), a estrela **Favoritar** / **Remover dos favoritos**, o alfinete **Fixar** / **Desafixar** e o menu **Mais opções**, com **Cor da nota**, **Mover para pasta** e **Excluir**.
4. No próprio cartão da nota, o menu **Mais opções** (ícone de três pontos) traz **Fixar no topo** / **Desafixar**, **Adicionar aos favoritos** / **Remover dos favoritos**, **Mover para pasta**, **Cor da nota**, **Duplicar** e **Excluir**.

### 3. Criar pastas

1. Abra a aba **Pastas** e toque em **Nova pasta**.
2. Na folha **Nova pasta**, informe o **Nome da pasta**, escolha opcionalmente um **Ícone** e uma **Cor** e, se quiser, selecione a **Pasta pai** para criá-la dentro de outra pasta.
3. Toque em **Criar**.
4. Para criar uma subpasta, use o menu **Opções da pasta** (três pontos) de uma pasta existente e escolha **Nova subpasta**. O mesmo menu traz **Editar pasta**, **Mover pasta** e **Excluir pasta**; esses três também aparecem no menu **Opções da pasta** dentro da própria pasta.

### 4. Organizar e mover anotações

1. Para mover uma nota, abra a nota e toque no botão com o nome da pasta no topo do editor, ou use **Mais opções > Mover para pasta** no cartão. No diálogo **Mover nota**, escolha a pasta de destino (inclusive **Sem pasta**).
2. Para fixar ou favoritar, use o menu **Mais opções** do cartão ou os botões no topo do editor. Notas fixadas aparecem na seção **Fixadas** da tela inicial.
3. Para mudar a ordem das listas, vá em **Configurações > Ordenação das notas** e escolha uma opção na janela **Ordenar notas por**.
4. Para buscar, toque em **Buscar** (lupa) na tela inicial ou na aba **Favoritos** e digite em **Buscar em títulos e textos…**. O botão **Limpar busca** (X) apaga o termo.

### 5. Excluir anotações

1. No cartão da nota, abra **Mais opções** e toque em **Excluir**.
2. Confirme no diálogo **Excluir nota** (**Excluir "Título"? Esta ação não pode ser desfeita.**). Em uma nota nova ainda não salva, o diálogo pergunta **Descartar esta nota?**.
3. A exclusão é definitiva: não há lixeira nem forma de desfazer.
4. Para excluir uma pasta, use **Opções da pasta > Excluir pasta**. O diálogo de confirmação avisa quantas subpastas e notas serão excluídas junto com ela.

## Tecnologias utilizadas

- Flutter 3.50.3 (canal stable) e Dart 3.14.3 (`environment: sdk: ^3.14.3` no `pubspec.yaml`).
- Estado: `flutter_riverpod` ^3.5.0.
- Navegação: `go_router` ^18.2.1 (shell com as quatro abas, mais as telas de editor e busca).
- Banco local: `drift` ^2.36.0 e `drift_flutter` ^0.3.1, com `sqlite3` ^3.9.3. O código gerado é produzido com `drift_dev` ^2.36.0 e `build_runner` ^2.17.2.
- Editor de texto: `flutter_quill` ^11.6.0.
- Imagens e arquivos: `image_picker` ^1.2.4, `path_provider` ^2.1.7 e `path` ^1.9.1.
- Links: `url_launcher` ^6.3.3.
- Localização: `flutter_localizations` (locale `pt_BR`) e `FlutterQuillLocalizations`.
- Ícones: `cupertino_icons` ^1.0.8 e Material Icons.
- Qualidade: `flutter_lints` ^6.0.0 e `flutter_test`.
- Android: Gradle 9.5.0, Android Gradle Plugin 9.3.1, Kotlin 2.4.20, Java/Kotlin 17, `applicationId` `br.com.notely.notely`.

## Executar o projeto localmente

### Pré-requisitos

- Flutter 3.50.3 no canal stable (inclui Dart 3.14.3). Rode `flutter doctor` e verifique se o Android toolchain está OK.
- Android SDK, com um emulador configurado ou um aparelho Android com depuração USB ativada.
- JDK 17, exigido pela configuração de Java/Kotlin do projeto.

### Passos

```bash
git clone https://github.com/Helelys/notely.git
cd notely
flutter pub get
flutter run
```

No Windows, os mesmos comandos funcionam no PowerShell ou no terminal do VS Code, desde que o Flutter esteja no `PATH`.

### Outros comandos

```bash
# Gera o APK de release em build/app/outputs/flutter-apk/app-release.apk
flutter build apk --release

# Instala no aparelho conectado (usa o último build gerado)
flutter install

# Testes e análise estática
flutter test
flutter analyze

# Regenera o código do Drift (necessário só ao alterar tabelas/DAOs)
dart run build_runner build --delete-conflicting-outputs
```

O código gerado pelo Drift (`lib/core/database/app_database.g.dart`) já está versionado no repositório, então o projeto compila logo após o `flutter pub get`.

## Estrutura do projeto

```text
lib/
  main.dart          # ponto de entrada do app
  app/               # MaterialApp, tema claro/escuro, rotas (go_router) e shell com as abas
  core/              # banco Drift e DAOs, repositórios, modelos, regras de domínio
                     # (busca, ordenação, árvore de pastas), formatação, serviços e utilitários
  features/          # telas por funcionalidade: home, editor, folders, favorites, search,
                     # settings e notes (ações sobre notas)
  shared/            # widgets e recursos reutilizáveis (cartão de nota, seletor de cor,
                     # diálogo de confirmação, estados vazios, paleta de cores)
test/                # testes unitários e de widget espelhando lib/: repositórios, busca,
                     # ordenação, editor, codificação de texto etc.
android/             # projeto Android (Gradle/Kotlin); é a única plataforma configurada
```

## Armazenamento e privacidade

- Notas, pastas, anexos e preferências ficam em um banco SQLite local chamado `notely`, criado pelo Drift (`driftDatabase(name: 'notely')`) no armazenamento interno privado do aplicativo. As tabelas são `folders`, `notes`, `attachments` e `settings`.
- Imagens inseridas nas notas são copiadas para uma subpasta `attachments` dentro do diretório de documentos do próprio app (`path_provider`).
- Tema, ordenação e visibilidade da barra de formatação são guardados na tabela `settings` do mesmo banco.
- O `AndroidManifest.xml` não declara permissão de acesso à internet. Links tocados nas notas são abertos por um aplicativo externo (navegador, e-mail etc.) via `url_launcher`.
- Não há contas, sincronização, backup automático nem criptografia adicional dos dados; tudo fica somente no aparelho.
- Como os dados ficam no armazenamento privado do app, desinstalar o Notely remove notas, pastas e imagens.
- Em **Configurações > Limpar arquivos órfãos** é possível apagar imagens da pasta `attachments` que não são referenciadas por nenhuma nota.

## Contribuição e licença

O projeto não tem licença definida: não existe arquivo `LICENSE` no repositório, e portanto o código não deve ser tratado como open source sob nenhuma licença específica. Para usar, distribuir ou contribuir, combine os termos com o responsável pelo projeto.

Sugestões e correções podem ser enviadas pelo repositório em https://github.com/Helelys/notely (issues ou pull requests). Antes de enviar uma contribuição, rode `flutter analyze` e `flutter test` e mantenha os dois sem erros; o projeto segue as regras do `flutter_lints` configuradas em `analysis_options.yaml`.
