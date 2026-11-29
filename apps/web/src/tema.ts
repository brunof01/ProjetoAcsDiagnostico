// Tema do painel (visual Órbita com as cores Fibra): cores, fonte, raios e padrões dos componentes do Mantine.

import { createTheme, type MantineColorsTuple } from '@mantine/core'

// Laranja das ações; o tom 5 é o laranja da marca (#f7851e).
const laranja: MantineColorsTuple = [
  '#fff4e8',
  '#ffe2c7',
  '#ffc893',
  '#ffad5c',
  '#fb9637',
  '#f7851e',
  '#dc7012',
  '#b5520a',
  '#8f4007',
  '#6b2f04',
]

// Azul dos links e textos de destaque.
const azul: MantineColorsTuple = [
  '#e6f1f8',
  '#c7e2f2',
  '#94c9e8',
  '#5cafdc',
  '#3398cf',
  '#1585c4',
  '#0a77b3',
  '#0a6fa8',
  '#085a88',
  '#064568',
]

// Tons do modo escuro: 0 é o texto, 2 o texto fraco, 4 e 5 as bordas, 6 os campos e 7 os cartões.
const escuro: MantineColorsTuple = [
  '#e7eef7',
  '#c9d6e4',
  '#9bb0c8',
  '#7891ab',
  '#35566a',
  '#1d3352',
  '#16294a',
  '#0f2036',
  '#0a1626',
  '#060e1a',
]

export const tema = createTheme({
  primaryColor: 'laranja',
  primaryShade: 5,
  autoContrast: true,
  black: '#0b1f3a',
  colors: { laranja, azul, dark: escuro },
  fontFamily: 'Sora, system-ui, -apple-system, "Segoe UI", Roboto, sans-serif',
  fontFamilyMonospace: 'ui-monospace, SFMono-Regular, Menlo, Consolas, monospace',
  headings: { fontFamily: 'Sora, system-ui, sans-serif', fontWeight: '800' },
  defaultRadius: 'md',
  radius: { xs: '8px', sm: '12px', md: '16px', lg: '28px', xl: '999px' },
  components: {
    Button: { defaultProps: { radius: 'xl' } },
    ActionIcon: { defaultProps: { radius: 'xl' } },
    Anchor: { defaultProps: { c: 'azul' } },
    Badge: { defaultProps: { radius: 'xl', size: 'lg' }, styles: { root: { textTransform: 'none', fontWeight: 600 } } },
    Paper: { defaultProps: { radius: 'lg' } },
    Modal: { defaultProps: { radius: 'lg', padding: 'lg' } },
    Alert: { defaultProps: { radius: 'md' } },
  },
})
