-- Instagram: пост одной остановкой.
--
-- В ленте каждый пост разбит на кучу отдельных элементов: пауза, звук, метки,
-- само медиа с подписью и счётчиками, кнопка «Ещё». Скрипт склеивает пост в
-- один элемент, а всё, что внутри, отдаёт действиями.
--
-- Дерево Instagram: строка поста — это ViewGroup, внутри которой лежат
-- video_container с кнопкой «Приостановить», блок со звуком (ViewGroup с
-- LinearLayout «Включить звук» внутри), indicator_background_view («Посмотрите,
-- кто отмечен»), media_group с подписью и счётчиками и row_feed_profile_header
-- с кнопкой media_option_button.
--
-- Привязка — по row_feed_profile_header: он есть только у самой строки поста.
--
-- group сам по себе детей из свайпа не убирает — они остаются отдельными
-- остановками. Поэтому каждый лишний элемент прячется своей правилой: hide
-- убирает элемент из свайпа, но оставляет его в дереве, так что действия
-- по-прежнему могут его нажать.
--
-- Область внутри поста одним запросом не задать: inside не принимает has, а
-- has не принимает другой has. Поэтому элементы перечислены по одному.
--
-- Меню «Действия для публикации» — bottom sheet со строками
-- action_sheet_row_text_view. Оно появляется только по нажатию, поэтому каждая
-- строка меню — своё действие: скрипт открывает меню, ждёт нужную строку и
-- нажимает её. Названия строк зависят от поста и состояния, поэтому ищем по
-- обрывку слова, а не по точному тексту.

local manifest = {
  id = 'instagram-post',
  name = 'Instagram: пост одной остановкой',
  version = '0.6',
  author = 'Ильяс',
  minApiVersion = 2,
  testedApiVersion = 3,
  description = 'Склеивает пост в ленте Instagram в один элемент и отдаёт его кнопки действиями.',
  apps = { 'com.instagram.android' },
  permissions = { 'screen', 'speech', 'actions', 'input' },
  rules = {
    -- Строка поста целиком — один элемент.
    {
      match = {
        className = 'ViewGroup',
        has = { id = 'row_feed_profile_header' },
      },
      group = true,
    },

    -- Видео: пауза, метки и переключатель звука.
    { match = { className = 'Button', textContains = 'Приостановить' }, hide = true },
    { match = { className = 'Button', textContains = 'Воспроизвести' }, hide = true },
    { match = { id = 'indicator_background_view' }, hide = 'all' },

    -- Звук: нажимается сам блок, а описание лежит во вложенном LinearLayout,
    -- поэтому прячем и блок, и подпись — в обоих состояниях.
    { match = { clickable = true, has = { textContains = 'Включить звук' } }, hide = true },
    { match = { textContains = 'Включить звук' }, hide = true },
    { match = { clickable = true, has = { textContains = 'Выключить звук' } }, hide = true },
    { match = { textContains = 'Выключить звук' }, hide = true },

    -- Само медиа: его текст уже читается из склеенного поста, отдельной
    -- остановкой он не нужен.
    { match = { id = 'media_group' }, hide = true },

    -- Кнопка «Ещё» у имени автора и кнопки под постом.
    { match = { id = 'media_option_button' }, hide = true },
    { match = { textContains = 'ействия с публикацией' }, hide = true },
    { match = { textContains = 'охранен' }, hide = true },
    { match = { textContains = 'Сохранить' }, hide = true },
  },
}

-- Действие, которое при запуске заново ищет элемент внутри поста и нажимает его.
local function press(title, query)
  return {
    title = title,
    run = function(item)
      item:refresh()
      local target = item:find(query)
      if target then
        target:click()
      end
    end,
  }
end

-- Действие из меню «Действия для публикации»: открывает меню и жмёт свою строку.
local function menuAction(title, fragment)
  return {
    title = title,
    run = function(item)
      item:refresh()
      local button = item:find({ id = 'media_option_button' })
      if not button then
        return
      end
      button:click()
      local row = sf.screen.waitFor({
        id = 'action_sheet_row_text_view',
        textContains = fragment,
      }, 4000)
      if row then
        row:click()
      end
    end,
  }
end

sf.onActions(function(item)
  -- Действия только для поста: у него внутри есть кнопка «Ещё».
  if not item:find({ id = 'media_option_button' }) then
    return
  end

  local actions = {}

  local pause = item:find({ className = 'Button', textContains = 'Приостановить' })
  if pause then
    actions[#actions + 1] = press(pause.contentDescription or 'Пауза', { className = 'Button', textContains = 'Приостановить' })
  else
    local play = item:find({ className = 'Button', textContains = 'Воспроизвести' })
    if play then
      actions[#actions + 1] = press(play.contentDescription or 'Воспроизвести', { className = 'Button', textContains = 'Воспроизвести' })
    end
  end

  local sound = item:find({ clickable = true, has = { textContains = 'Включить звук' } })
  if sound then
    actions[#actions + 1] = press('Включить звук', { clickable = true, has = { textContains = 'Включить звук' } })
  else
    local mute = item:find({ clickable = true, has = { textContains = 'Выключить звук' } })
    if mute then
      actions[#actions + 1] = press('Выключить звук', { clickable = true, has = { textContains = 'Выключить звук' } })
    end
  end

  if item:find({ id = 'indicator_background_view' }) then
    actions[#actions + 1] = press('Кто отмечен', { id = 'indicator_background_view' })
  end

  actions[#actions + 1] = menuAction('Нравится', 'равится')
  actions[#actions + 1] = menuAction('Комментарий', 'омментари')
  actions[#actions + 1] = menuAction('Отправить публикацию', 'тправить публикацию')
  actions[#actions + 1] = menuAction('В сохранённое', 'охранен')
  actions[#actions + 1] = menuAction('В подборку', 'одборк')
  actions[#actions + 1] = menuAction('Больше действий', 'Больше действий')

  return actions
end)

print('Instagram: пост одной остановкой, версия 0.6 загружена')
