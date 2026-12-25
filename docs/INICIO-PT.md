# OpenTrialDesign 0.5.2 em português

## Executar localmente

Na pasta do projeto, com o Docker e o Compose v2 instalados, execute
`docker compose up --build -d`. Aguarde o estado saudável em
`docker compose ps` e abra [localhost:3838](http://localhost:3838).
Selecione **PT-BR** na barra superior. Para encerrar, execute
`docker compose down`.

## Reproduzir o primeiro estudo

1. Abra **Análises avançadas** e selecione **Comparações de Dunnett**.
2. Mantenha três tratamentos e um controle, diferença de 0,5, desvio padrão
   conhecido de 1, alfa unilateral de 0,025 e poder por comparação de 0,8.
3. Confira as premissas e clique em **Executar análise**. O resultado esperado
   é de 82 participantes por braço, 328 no total e poder de 80,31% por comparação.
4. Altere o número de braços. O aviso de desatualização indica que os arquivos
   ainda correspondem ao cálculo anterior. Recalcule para aplicar a mudança.
5. Em **Projetos e exportações**, salve o JSON e o script R. Em **Relatórios
   científicos**, selecione o cálculo salvo e escolha Word, HTML ou PDF.

## Escolher o método

- O planejador de estudos permite incluir centros, custos e tempo de recrutamento.
  A análise por grupos pressupõe tamanhos iguais e grupos independentes.
- A bioequivalência usa duas sequências AB/BA. Justifique os limites e o
  intervalo entre períodos. Informe o coeficiente de variação como fração.
- A comparação bayesiana usa contagens agregadas de respostas favoráveis.
  A probabilidade posterior não determina por si só o erro tipo I.
- A simulação de recrutamento inclui preparação e acompanhamento no prazo.
  Os percentis de duração descrevem variação entre estudos. O intervalo de
  Monte Carlo mede a precisão da probabilidade estimada.

A biblioteca aceita títulos traduzidos, títulos em inglês e códigos como
`TD-023`. A saída bruta dos motores preserva o idioma original. Use dados
sintéticos e obtenha revisão estatística independente antes de aplicar o
resultado a um protocolo. Consulte o [guia completo](../vignettes/user-guide.Rmd).
