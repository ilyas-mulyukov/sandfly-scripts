-- Nekogram: кнопки «Поделиться» и расшифровки — в Actions сообщения.
--
-- В каналах у каждого сообщения есть кнопка «Поделиться» (ImageButton с
-- описанием Share) — отдельная остановка свайпа посреди текста. У голосовых
-- сообщений к ней добавляется кнопка расшифровки. Скрипт убирает обе из свайпа
-- и добавляет их в меню Actions самого сообщения: кнопки не пропадают, а
-- переезжают туда.
--
-- Дерево Nekogram: сообщение — это ViewGroup с focusable и действиями Reply,
-- Copy, Forward…; «Поделиться» и расшифровка лежат внутри него отдельными
-- элементами. Поэтому правила для Actions навешиваются на сообщение, у
-- которого внутри есть нужная кнопка: SandFly сначала ищет цель действия
-- внутри сообщения, в котором открыто меню, и попадает в его собственную
-- кнопку, а не в первую на экране.
--
-- Действия из всех подошедших правил складываются в один список. Поэтому здесь
-- одно правило на одно действие: у голосового сообщения подходят оба правила и
-- в меню оказывается по одному пункту каждого. Нельзя писать два правила, где
-- списки пересекаются, — «Поделиться» задвоится.
--
-- Версия 0.5: у правил скрытия расшифровки появился className = 'Button'.
-- В 0.4 они искали только textContains = 'асшифров', а текст самого сообщения
-- SandFly тоже считает текстом элемента — и сообщение целиком, где встречалось
-- слово «расшифровка», пропадало из свайпа. Отсюда пустой экран в чате, где
-- обсуждали расшифровку. Кнопка — это Button, поэтому ограничение по классу
-- оставляет правило только на ней. По той же причине и в действиях цель
-- ищется как Button, а не по одному тексту.
--
-- Надпись кнопки зависит и от языка, и от состояния: до расшифровки
-- «Открыть расшифровку», после — «Показать расшифровку» / «Скрыть расшифровку»,
-- в английском — Open Voice Transcription / Show transcript. Поэтому ищем по
-- обрывку слова, а не по точному тексту.

local manifest = {
  id = 'nekogram-message-actions',
  name = 'Nekogram: кнопки сообщений в Actions',
  version = '0.5',
  author = 'Ильяс',
  minApiVersion = 2,
  testedApiVersion = 3,
  description = 'Убирает «Поделиться» и кнопку расшифровки из свайпа по сообщениям Nekogram и добавляет их в Actions сообщения.',
  apps = { 'tw.nekomimi.nekogram' },
  permissions = { 'screen', 'speech', 'actions', 'input' },
  rules = {
    -- Скрываем сами кнопки: из свайпа они уходят, но остаются в дереве, так
    -- что действия ниже могут их нажать.
    {
      match = {
        className = 'ImageButton',
        contentDescription = 'Share',
        inside = { role = 'list' },
      },
      hide = true,
    },
    {
      match = {
        className = 'ImageButton',
        contentDescription = 'Поделиться',
        inside = { role = 'list' },
      },
      hide = true,
    },
    -- Только Button: иначе правило задевает само сообщение, в тексте которого
    -- встретилось слово «расшифровка».
    {
      match = {
        className = 'Button',
        textContains = 'асшифров',
        inside = { role = 'list' },
      },
      hide = true,
    },
    {
      match = {
        className = 'Button',
        textContains = 'transcri',
        inside = { role = 'list' },
      },
      hide = true,
    },

    -- Голосовое сообщение: расшифровка.
    {
      match = {
        className = 'ViewGroup',
        focusable = true,
        has = { className = 'Button', textContains = 'асшифров' },
      },
      actions = {
        { title = 'Показать расшифровку', click = { className = 'Button', textContains = 'асшифров' } },
      },
    },
    {
      match = {
        className = 'ViewGroup',
        focusable = true,
        has = { className = 'Button', textContains = 'transcri' },
      },
      actions = {
        { title = 'Show transcript', click = { className = 'Button', textContains = 'transcri' } },
      },
    },

    -- Любое сообщение с «Поделиться», голосовое в том числе.
    {
      match = {
        className = 'ViewGroup',
        focusable = true,
        has = { className = 'ImageButton', contentDescription = 'Share' },
      },
      actions = {
        { title = 'Поделиться', click = { className = 'ImageButton', contentDescription = 'Share' } },
      },
    },
    {
      match = {
        className = 'ViewGroup',
        focusable = true,
        has = { className = 'ImageButton', contentDescription = 'Поделиться' },
      },
      actions = {
        { title = 'Поделиться', click = { className = 'ImageButton', contentDescription = 'Поделиться' } },
      },
    },
  },
}

print('Nekogram: кнопки сообщений в Actions, версия 0.5 загружена')
