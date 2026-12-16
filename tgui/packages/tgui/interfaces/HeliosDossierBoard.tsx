// THIS IS AN CRIMSON UI FILE
// Helios Overnight Services dossier board

import { useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Input,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
  Tabs,
} from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type Option = {
  value: string;
  label: string;
};

type Answers = Partial<
  Record<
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

type Dossier = {
  id: number;
  first_name: string;
  answers: Answers | [];
  submitted: boolean;
  submitted_by: string | null;
  payout: number;
};

type Data = {
  drawn_up: boolean;
  can_edit: boolean;
  dossiers: Dossier[];
  photos: Record<string, string | null>;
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

// BYOND sends an empty list as [] instead of {}
const getAnswers = (dossier: Dossier): Answers =>
  Array.isArray(dossier.answers) ? {} : dossier.answers;

const labelOf = (options: Option[], value?: string) =>
  options.find((option) => option.value === value)?.label;

export const HeliosDossierBoard = (props) => {
  const { data } = useBackend<Data>();
  const { drawn_up, dossiers = [] } = data;
  const [selectedId, setSelectedId] = useState<number | null>(null);

  const selected =
    dossiers.find((dossier) => dossier.id === selectedId) || dossiers[0];

  return (
    <Window title="Доска досье «Гелиоса»" width={760} height={640}>
      <Window.Content className="HeliosDossierBoard">
        <Box className="HeliosDossierBoard__header">
          <Box className="HeliosDossierBoard__sun">☼</Box>
          <Box className="HeliosDossierBoard__overline">НОЧНАЯ СЛУЖБА</Box>
          <Box className="HeliosDossierBoard__title">ГЕЛИОС</Box>
        </Box>
        {!drawn_up ? (
          <NoticeBox info>Досье ещё не составлены. Загляните позже.</NoticeBox>
        ) : !dossiers.length ? (
          <NoticeBox info>Сегодня досье нет.</NoticeBox>
        ) : (
          <Stack height="calc(100% - 78px)">
            <Stack.Item width="190px">
              <Section fill scrollable title="Дела">
                <Tabs vertical>
                  {dossiers.map((dossier) => (
                    <Tabs.Tab
                      key={dossier.id}
                      selected={dossier.id === selected?.id}
                      icon={dossier.submitted ? 'folder-closed' : 'folder-open'}
                      onClick={() => setSelectedId(dossier.id)}
                    >
                      №{dossier.id} {dossier.first_name}
                    </Tabs.Tab>
                  ))}
                </Tabs>
              </Section>
            </Stack.Item>
            <Stack.Item grow>
              {selected && <DossierView key={selected.id} dossier={selected} />}
            </Stack.Item>
          </Stack>
        )}
      </Window.Content>
    </Window>
  );
};

const DossierView = (props: { dossier: Dossier }) => {
  const { act, data } = useBackend<Data>();
  const { dossier } = props;
  const {
    can_edit,
    photos = {},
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
  const answers = getAnswers(dossier);
  // BYOND sends FALSE as 0, and React prints a 0 left of && on the page
  const editable = !!can_edit && !dossier.submitted;
  const photo = photos[String(dossier.id)];

  const setField = (field: string, value: string | null) =>
    act('set_field', { id: dossier.id, field, value });

  const allFactions: Option[] = [
    { value: answer_none, label: 'Без фракции' },
    ...faction_options,
  ];
  const jobOptions: Option[] = answers.faction
    ? job_options[answers.faction] || []
    : [];

  // Clan for vampires, the domitor's clan for ghouls, tribe for garou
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

  return (
    <Section
      fill
      scrollable
      title={`Досье №${dossier.id}`}
      buttons={
        editable && (
          <Button
            icon="paper-plane"
            onClick={() => act('submit', { id: dossier.id })}
          >
            Отправить досье
          </Button>
        )
      }
    >
      {!!dossier.submitted && (
        <NoticeBox success>
          {`Дело закрыто${dossier.submitted_by ? ` (${dossier.submitted_by})` : ''}. Выплачено каждому сотруднику: $${dossier.payout}.`}
        </NoticeBox>
      )}
      {!can_edit && !dossier.submitted && (
        <NoticeBox>
          Заполнять досье могут только сотрудники «Гелиоса».
        </NoticeBox>
      )}
      <Stack>
        <Stack.Item>
          {photo ? (
            <img
              alt={dossier.first_name}
              src={`data:image/png;base64,${photo}`}
              width={128}
              height={128}
              style={{
                imageRendering: 'pixelated',
                border: '1px solid #888',
                background: '#ddd',
              }}
            />
          ) : (
            <Box
              width="128px"
              height="128px"
              textAlign="center"
              style={{ border: '1px solid #888', lineHeight: '128px' }}
            >
              Нет фото
            </Box>
          )}
        </Stack.Item>
        <Stack.Item grow>
          <LabeledList>
            <LabeledList.Item label="Имя">
              <Box className="HeliosDossierBoard__value">
                {dossier.first_name}
              </Box>
            </LabeledList.Item>
            <TextField
              label="Фамилия"
              field="surname"
              noneLabel="Нет фамилии"
              value={answers.surname}
              answerNone={answer_none}
              editable={editable}
              onSet={setField}
            />
            <TextField
              label="Телефон"
              field="phone"
              noneLabel="Нет телефона"
              value={answers.phone}
              answerNone={answer_none}
              editable={editable}
              onSet={setField}
            />
            <LabeledList.Item label="Фракция">
              {editable ? (
                <Dropdown
                  width="100%"
                  options={allFactions.map((option) => ({
                    displayText: option.label,
                    value: option.value,
                  }))}
                  selected={answers.faction}
                  displayText={labelOf(allFactions, answers.faction)}
                  placeholder="Не выбрано"
                  onSelected={(value) => setField('faction', String(value))}
                />
              ) : (
                labelOf(allFactions, answers.faction) || '—'
              )}
            </LabeledList.Item>
            <LabeledList.Item label="Должность">
              {editable ? (
                <Dropdown
                  width="100%"
                  disabled={!answers.faction}
                  options={jobOptions.map((option) => ({
                    displayText: option.label,
                    value: option.value,
                  }))}
                  selected={answers.job}
                  displayText={labelOf(jobOptions, answers.job)}
                  placeholder={
                    answers.faction ? 'Не выбрано' : 'Сначала выберите фракцию'
                  }
                  onSelected={(value) => setField('job', String(value))}
                />
              ) : (
                labelOf(jobOptions, answers.job) || '—'
              )}
            </LabeledList.Item>
            <LabeledList.Item label="Вид">
              {editable ? (
                <Dropdown
                  width="100%"
                  options={splat_options.map((option) => ({
                    displayText: option.label,
                    value: option.value,
                  }))}
                  selected={answers.splat}
                  displayText={labelOf(splat_options, answers.splat)}
                  placeholder="Не выбрано"
                  onSelected={(value) => setField('splat', String(value))}
                />
              ) : (
                labelOf(splat_options, answers.splat) || '—'
              )}
            </LabeledList.Item>
            {answers.splat !== splat_kindred && (
              <LabeledList.Item label="Группа крови">
                {editable ? (
                  <Dropdown
                    width="100%"
                    options={blood_options.map((option) => ({
                      displayText: option.label,
                      value: option.value,
                    }))}
                    selected={answers.blood}
                    displayText={labelOf(blood_options, answers.blood)}
                    placeholder="Не выбрано"
                    onSelected={(value) => setField('blood', String(value))}
                  />
                ) : (
                  labelOf(blood_options, answers.blood) || '—'
                )}
              </LabeledList.Item>
            )}
          </LabeledList>
        </Stack.Item>
      </Stack>
      <LabeledList>
        <LabeledList.Item label="Отпечатки">
          {editable ? (
            <Input
              fluid
              maxLength={63}
              value={answers.fingerprint || ''}
              placeholder="Строка из отчёта набора криминалиста"
              onBlur={(value) => setField('fingerprint', value)}
              onEnter={(value) => setField('fingerprint', value)}
            />
          ) : (
            answers.fingerprint || '—'
          )}
        </LabeledList.Item>
      </LabeledList>
      <Section title="Сложная графа" mt={1}>
        {!subsplatOptions ? (
          <Box color="label">
            Для выбранного существа эта графа не заполняется.
          </Box>
        ) : (
          <LabeledList>
            <LabeledList.Item label={subsplatLabel}>
              {editable ? (
                <Dropdown
                  width="100%"
                  options={subsplatOptions.map((option) => ({
                    displayText: option.label,
                    value: option.value,
                  }))}
                  selected={answers.subsplat}
                  displayText={labelOf(subsplatOptions, answers.subsplat)}
                  placeholder="Не выбрано"
                  onSelected={(value) => setField('subsplat', String(value))}
                />
              ) : (
                labelOf(subsplatOptions, answers.subsplat) || '—'
              )}
            </LabeledList.Item>
          </LabeledList>
        )}
      </Section>
    </Section>
  );
};

type TextFieldProps = {
  label: string;
  field: string;
  noneLabel: string;
  value?: string;
  answerNone: string;
  editable: boolean;
  onSet: (field: string, value: string | null) => void;
};

const TextField = (props: TextFieldProps) => {
  const { label, field, noneLabel, value, answerNone, editable, onSet } = props;
  const isNone = value === answerNone;

  if (!editable) {
    return (
      <LabeledList.Item label={label}>
        {isNone ? noneLabel : value || '—'}
      </LabeledList.Item>
    );
  }

  return (
    <LabeledList.Item
      label={label}
      buttons={
        <Button.Checkbox
          checked={isNone}
          onClick={() => onSet(field, isNone ? null : answerNone)}
        >
          {noneLabel}
        </Button.Checkbox>
      }
    >
      <Input
        fluid
        maxLength={63}
        disabled={isNone}
        value={isNone ? '' : value || ''}
        onBlur={(newValue) => onSet(field, newValue)}
        onEnter={(newValue) => onSet(field, newValue)}
      />
    </LabeledList.Item>
  );
};
