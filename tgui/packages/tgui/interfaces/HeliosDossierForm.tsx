// THIS IS AN CRIMSON UI FILE
// Blank dossier form of the Helios Overnight Services

import {
  Box,
  Button,
  Dropdown,
  Input,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type Option = {
  value: string;
  label: string;
};

type Answers = Partial<
  Record<
    | 'name'
    | 'surname'
    | 'phone'
    | 'faction'
    | 'job'
    | 'splat'
    | 'subsplat'
    | 'blood'
    | 'fingerprint',
    string
  >
>;

type Data = {
  answers: Answers | [];
  can_edit: boolean;
  can_sign: boolean;
  signed_by: string | null;
  signed_time: string | null;
  photo: string | null;
  splat_options: Option[];
  blood_options: Option[];
  faction_options: Option[];
  job_options: Record<string, Option[]>;
  clan_options: Option[];
  tribe_options: Option[];
  splat_kindred: string;
  splat_ghoul: string;
  splat_garou: string;
  answer_none: string;
};

const labelOf = (options: Option[], value?: string) =>
  options.find((option) => option.value === value)?.label;

const toDropdown = (options: Option[]) =>
  options.map((option) => ({ displayText: option.label, value: option.value }));

export const HeliosDossierForm = (props) => {
  const { act, data } = useBackend<Data>();
  const {
    signed_by,
    signed_time,
    photo,
    splat_options = [],
    blood_options = [],
    faction_options = [],
    job_options = {},
    clan_options = [],
    tribe_options = [],
    splat_kindred,
    splat_ghoul,
    splat_garou,
    answer_none,
  } = data;
  // BYOND sends FALSE as 0, and React prints a 0 left of && on the page
  const can_edit = !!data.can_edit;
  const can_sign = !!data.can_sign;
  // BYOND sends an empty list as [] instead of {}
  const answers: Answers = Array.isArray(data.answers) ? {} : data.answers;

  const setField = (field: string, value: string | null) =>
    act('set_field', { field, value });

  const allFactions: Option[] = [
    { value: answer_none, label: 'Без фракции' },
    ...faction_options,
  ];
  const jobs: Option[] =
    (answers.faction && job_options[answers.faction]) || [];
  const subsplatOptions =
    answers.splat === splat_kindred || answers.splat === splat_ghoul
      ? clan_options
      : answers.splat === splat_garou
        ? tribe_options
        : null;
  const subsplatLabel =
    answers.splat === splat_kindred
      ? 'Клан'
      : answers.splat === splat_ghoul
        ? 'Клан домитора'
        : 'Племя';

  const choice = (
    field: string,
    options: Option[],
    value: string | undefined,
    disabled = false,
  ) =>
    can_edit ? (
      <Dropdown
        width="100%"
        disabled={disabled}
        options={toDropdown(options)}
        selected={value}
        displayText={labelOf(options, value)}
        placeholder="Не выбрано"
        onSelected={(selected) => setField(field, String(selected))}
      />
    ) : (
      labelOf(options, value) || '—'
    );

  const text = (field: string, value: string | undefined) =>
    can_edit ? (
      <Input
        fluid
        maxLength={63}
        value={value || ''}
        onBlur={(newValue) => setField(field, newValue)}
        onEnter={(newValue) => setField(field, newValue)}
      />
    ) : (
      value || '—'
    );

  const textWithNone = (
    field: string,
    value: string | undefined,
    noneLabel: string,
  ) => {
    const isNone = value === answer_none;
    if (!can_edit) {
      return isNone ? noneLabel : value || '—';
    }
    return (
      <Input
        fluid
        maxLength={63}
        disabled={isNone}
        value={isNone ? '' : value || ''}
        onBlur={(newValue) => setField(field, newValue)}
        onEnter={(newValue) => setField(field, newValue)}
      />
    );
  };

  const noneToggle = (
    field: string,
    value: string | undefined,
    noneLabel: string,
  ) =>
    can_edit && (
      <Button.Checkbox
        checked={value === answer_none}
        onClick={() =>
          setField(field, value === answer_none ? null : answer_none)
        }
      >
        {noneLabel}
      </Button.Checkbox>
    );

  return (
    <Window title="Бланк досье «Гелиоса»" width={620} height={640}>
      <Window.Content className="HeliosDossierBoard" scrollable>
        <Box className="HeliosDossierBoard__header">
          <Box className="HeliosDossierBoard__sun">☼</Box>
          <Box className="HeliosDossierBoard__overline">НОЧНАЯ СЛУЖБА</Box>
          <Box className="HeliosDossierBoard__title">ГЕЛИОС</Box>
        </Box>
        {signed_by ? (
          <NoticeBox>
            {`Заверено: ${signed_by}${signed_time ? `, ${signed_time}` : ''}. Изменить бланк нельзя.`}
          </NoticeBox>
        ) : (
          !can_edit && (
            <NoticeBox>Чтобы заполнять бланк, возьмите ручку.</NoticeBox>
          )
        )}
        <Section
          title="Досье"
          buttons={
            can_sign && (
              <Button icon="signature" onClick={() => act('sign')}>
                Подписать и заверить
              </Button>
            )
          }
        >
          <Stack>
            <Stack.Item>
              {photo ? (
                <img
                  alt="Фото"
                  src={`data:image/png;base64,${photo}`}
                  width={128}
                  height={128}
                  style={{
                    imageRendering: 'pixelated',
                    border: '1px solid #4a4a4a',
                  }}
                />
              ) : (
                <Box
                  width="128px"
                  height="128px"
                  textAlign="center"
                  style={{
                    border: '1px solid #3a3a3a',
                    paddingTop: '44px',
                    color: '#7d7d7d',
                    fontSize: '11px',
                  }}
                >
                  Нет фото.
                  <br />
                  Щёлкните фотографией
                  <br />
                  по бланку.
                </Box>
              )}
            </Stack.Item>
            <Stack.Item grow>
              <LabeledList>
                <LabeledList.Item label="Имя">
                  {text('name', answers.name)}
                </LabeledList.Item>
                <LabeledList.Item
                  label="Фамилия"
                  buttons={noneToggle(
                    'surname',
                    answers.surname,
                    'Нет фамилии',
                  )}
                >
                  {textWithNone('surname', answers.surname, 'Нет фамилии')}
                </LabeledList.Item>
                <LabeledList.Item
                  label="Телефон"
                  buttons={noneToggle('phone', answers.phone, 'Нет телефона')}
                >
                  {textWithNone('phone', answers.phone, 'Нет телефона')}
                </LabeledList.Item>
                <LabeledList.Item label="Фракция">
                  {choice('faction', allFactions, answers.faction)}
                </LabeledList.Item>
                <LabeledList.Item label="Должность">
                  {choice('job', jobs, answers.job, !answers.faction)}
                </LabeledList.Item>
                <LabeledList.Item label="Вид">
                  {choice('splat', splat_options, answers.splat)}
                </LabeledList.Item>
                {answers.splat !== splat_kindred && (
                  <LabeledList.Item label="Группа крови">
                    {choice('blood', blood_options, answers.blood)}
                  </LabeledList.Item>
                )}
                {subsplatOptions && (
                  <LabeledList.Item label={subsplatLabel}>
                    {choice('subsplat', subsplatOptions, answers.subsplat)}
                  </LabeledList.Item>
                )}
              </LabeledList>
            </Stack.Item>
          </Stack>
          <LabeledList>
            <LabeledList.Item label="Отпечатки">
              {text('fingerprint', answers.fingerprint)}
            </LabeledList.Item>
          </LabeledList>
        </Section>
      </Window.Content>
    </Window>
  );
};
