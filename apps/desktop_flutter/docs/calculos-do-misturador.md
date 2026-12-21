# Cálculos do misturador

Este documento explica como são calculadas as células da aba Misturador.

## 1. Média / IMO do alimento

A média representa a quantidade de matéria original consumida por dia.

Quando preenchida manualmente:

```text
Média do alimento = valor digitado em kg/dia
```

O total da etapa é:

```text
Média total = soma das médias dos alimentos
              + médias dos misturadores anteriores
```

Exemplo no Misturador 1:

| Alimento | Média |
|---|---:|
| Milho | 5 kg/dia |
| Silagem | 10 kg/dia |
| **Total** | **15 kg/dia** |

## 2. Batelada calculada

A batelada distribui a capacidade do misturador proporcionalmente à média de cada alimento:

```text
Batelada do alimento =
  Média do alimento ÷ Média total × Capacidade do misturador
```

Exemplo:

- Capacidade: 800 kg
- Média total: 15 kg/dia
- Média do milho: 5 kg/dia
- Média da silagem: 10 kg/dia

```text
Milho:
5 ÷ 15 × 800 = 266,67 kg

Silagem:
10 ÷ 15 × 800 = 533,33 kg
```

Total da batelada:

```text
266,67 + 533,33 = 800 kg
```

## 3. Percentual da batelada

O percentual de cada alimento é calculado assim:

```text
Percentual = Batelada do alimento ÷ Capacidade do misturador
```

No exemplo:

```text
Milho:
266,67 ÷ 800 = 33,33%

Silagem:
533,33 ÷ 800 = 66,67%
```

## 4. Ajuste da batelada

No misturador selecionado, a coluna **Ajuste da batelada (kg)** permite informar diretamente a quantidade desejada.

Exemplo:

- Capacidade do misturador: 800 kg
- Batelada ajustada do milho: 200 kg
- Batelada ajustada da silagem: 600 kg

O sistema calcula a participação considerando também a matéria seca (MS).

Se o milho tiver 88% de MS:

```text
MS do milho = 200 × 0,88 = 176 kg
```

Se a silagem tiver 35% de MS:

```text
MS da silagem = 600 × 0,35 = 210 kg
```

MS total:

```text
176 + 210 = 386 kg
```

Participação do milho:

```text
176 ÷ 386 = 45,60%
```

Participação da silagem:

```text
210 ÷ 386 = 54,40%
```

## 5. Cálculo inverso da média

Depois da batelada ajustada, o sistema calcula a média/IMO do alimento usando:

```text
Média do alimento = Participação de MS × IMO total da formulação
```

Supondo que o IMO total da formulação seja 20 kg/dia:

```text
Milho:
45,60% × 20 = 9,12 kg/dia

Silagem:
54,40% × 20 = 10,88 kg/dia
```

Assim, a batelada ajustada define a proporção da dieta, e a média diária é recalculada a partir dessa proporção.

## 6. Misturadores encadeados

Quando um misturador anterior participa do seguinte, ele aparece como uma linha adicional.

Exemplo:

- O Misturador 1 produz 15 kg/dia.
- Os alimentos próprios do Misturador 2 totalizam 25 kg/dia.
- O Misturador 2 recebe também os 15 kg/dia do Misturador 1.

```text
Total do Misturador 2 = 25 + 15 = 40 kg/dia
```

Se a capacidade do Misturador 2 for 1.000 kg:

```text
Batelada do Misturador 1 =
15 ÷ 40 × 1.000 = 375 kg
```

Os alimentos próprios do Misturador 2 dividem os 625 kg restantes proporcionalmente às suas médias.

