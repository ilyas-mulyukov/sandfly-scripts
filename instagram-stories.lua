-- Instagram: полоса историй одной остановкой.
--
-- В ленте полоса историй — это отдельная прокручиваемая лента, а в ней каждая
-- история своим элементом: двадцать с лишним остановок свайпа, пока доберёшься
-- до постов. Скрипт оставляет от всей полосы один элемент «Истории», а сами
-- истории отдаёт списком действий: в меню действий этого элемента свайп вверх и
-- вниз идёт по историям, двойной тап открывает выбранную.
--
-- Дерево Instagram: внутри ленты лежит RecyclerView с описанием «контейнер для
-- панели видео Reels» — это и есть полоса историй. В ней на каждую историю
-- приходится LinearLayout с id outer_container (clickable, focusable) и в нём
-- Button с описанием вида «История ник, 1 из 27, Непросмотренное.».
--
-- Версия 0.2 прятала истории, но полоса сама остановкой не была — прятать было
-- не на что, и истории просто исчезали. Поэтому теперь полоса склеена в один
-- элемент (group), а истории внутри неё по-прежнему скрыты, чтобы элемент не
-- читал двадцать семь названий подряд. Скрытые элементы остаются в дереве,
-- так что действия могут их нажать.

local manifest = {
  id = 'instagram-stories',
  name = 'Instagram: истории одной остановкой',
  version = '0.4',
  author = 'Ильяс',
  minApiVersion = 2,
  testedApiVersion = 3,
  description = 'Собирает полосу историй в ленте Instagram в одну остановку и отдаёт каждую историю действием.',
  apps = { 'com.instagram.android' },
  permissions = { 'screen', 'speech', 'actions', 'input' },
  rules = {
    -- Сами истории убираем из свайпа: и контейнер, и его кнопку.
    { match = { id = 'outer_container' }, hide = true },
    {
      match = {
        className = 'Button',
        inside = { id = 'outer_container' },
      },
      hide = true,
    },

    -- Всю полосу склеиваем в один элемент с понятным именем.
    {
      match = {
        className = 'RecyclerView',
        textContains = 'панели видео Reels',
      },
      group = true,
      label = 'Истории',
    },
  },
}

-- Действия для полосы историй: по одному на историю, с её собственным описанием.
sf.onActions(function(item)
  local first = item:find({ id = 'outer_container' })
  if not first then
    return
  end

  local stories = item:findAll({ id = 'outer_container' }, 50)
  local actions = {}
  for index, story in ipairs(stories) do
    local button = story:find({ className = 'Button' })
    local title = button and button.contentDescription or ('История ' .. index)
    actions[#actions + 1] = {
      title = title,
      run = function()
        -- Экран мог измениться, пока открыто меню: ищем заново по номеру.
        local fresh = sf.screen.findAll({ id = 'outer_container' }, 50)
        local target = fresh[index]
        if target then
          target:click()
        end
      end,
    }
  end
  return actions
end)

print('Instagram: истории одной остановкой, версия 0.4 загружена')
