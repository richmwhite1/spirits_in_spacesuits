-- Corpus metadata cleanup.
--
-- The corpus was ingested from filenames and loose drafts over several years, and
-- carried the scars: homily dates collapsed to 1 January, the real date left sitting
-- in the title as an "M-D" prefix, "Final Draft" suffixes, one untitled lecture,
-- essays ingested twice under two spellings, and eleven transcripts whose YouTube id
-- was guessed by fuzzy title match and guessed wrong (their own text carries the
-- correct URL). None of it mattered while the archive was only searched; it all
-- shows once answers cite a title, a date and a video link.
--
-- Evidence for the M-D reading: of the 42 affected titles, reading the prefix as
-- MM-DD puts 40 on a Sunday and all 42 on a valid date, and agrees with the YouTube
-- publish date within three days for two thirds. Reading it as DD-MM yields no
-- Sunday pattern and 17 impossible dates.
--
-- Talks with no recoverable day (retreat lecture series) are dated by year alone
-- rather than invented; duplicate essays are collapsed only where the two copies are
-- >= 95% identical (the differences being a byte-order mark or a stray date line).
--
-- Chunk text is not touched here: scripts/clean_chunk_headers.py strips the ingest
-- header out of chunk 0 and re-embeds those rows.

begin;

-- an LLM refusal note, not a transcript
delete from sean_chunks where source_type='transcript' and source_title='2012-10-07';
-- header line only, no body; the real talk is the "(1)" copy
delete from sean_chunks where source_type='transcript' and source_title='Ask an Irishman a Question and See What Happens!';
delete from sean_chunks where source_type='essay' and source_title='A Child''s Christmas in Cork copy';  -- 0.992 identical to A Child's Christmas in Cork
delete from sean_chunks where source_type='essay' and source_title='37. Do you still remember "the good ole days"? copy';  -- 0.999 identical to Do you still remember "the good ole days"?
delete from sean_chunks where source_type='essay' and source_title='34. From gods, to God, to Source';  -- 0.999 identical to From gods, to God, to Source
delete from sean_chunks where source_type='essay' and source_title='61. From Source, to Soul, to Ego and Back - Essay Two';  -- 0.999 identical to From Source, to Soul, to Ego and Back - Essay 
delete from sean_chunks where source_type='essay' and source_title='63. From Source, to Soul, to Ego and Back – Essay Four';  -- 1.000 identical to From Source, to Soul, to Ego and Back – Essay 
delete from sean_chunks where source_type='essay' and source_title='62. From Source, to Soul, to Ego and Back – Essay Three';  -- 1.000 identical to From Source, to Soul, to Ego and Back – Essay 
delete from sean_chunks where source_type='essay' and source_title='35. Gaia High School';  -- 0.994 identical to Gaia High School
delete from sean_chunks where source_type='essay' and source_title='Have You Time for A Think copy';  -- 0.995 identical to Have You Time for A Think
delete from sean_chunks where source_type='essay' and source_title='50. How Long before Heaven Gets Boring?';  -- 0.999 identical to How Long before Heaven Gets Boring?
delete from sean_chunks where source_type='essay' and source_title='48. How Pentecost Came to Be Hijacked';  -- 0.999 identical to How Pentecost Came to Be Hijacked
delete from sean_chunks where source_type='essay' and source_title='27. I Want Your Ego on A Platter';  -- 0.999 identical to I Want Your Ego on A Platter
delete from sean_chunks where source_type='essay' and source_title='55. In Whose Computer Game Are We Living? copy 2';  -- 0.999 identical to In Whose Computer Game Are We Living? copy
delete from sean_chunks where source_type='essay' and source_title='33. Incarnating Icebergs - A Frigid Metaphor of Evolution';  -- 0.997 identical to Incarnating Icebergs - A Frigid Metaphor of Ev
delete from sean_chunks where source_type='essay' and source_title='38. Justice & Forgiveness 1';  -- 0.999 identical to Justice & Forgiveness 1
delete from sean_chunks where source_type='essay' and source_title='39. Justice & Forgiveness 2 copy';  -- 0.999 identical to Justice & Forgiveness 2
delete from sean_chunks where source_type='essay' and source_title='40. Justice & Forgiveness 3 copy';  -- 0.999 identical to Justice & Forgiveness 3
delete from sean_chunks where source_type='essay' and source_title='41. Justice & Forgiveness 4 copy';  -- 0.999 identical to Justice & Forgiveness 4
delete from sean_chunks where source_type='essay' and source_title='45. Karma Gobblers';  -- 0.994 identical to Karma Gobblers
delete from sean_chunks where source_type='essay' and source_title='46. Pray, Tell Me What It Means';  -- 0.999 identical to Pray, Tell Me What It Means
delete from sean_chunks where source_type='essay' and source_title='47. Pray, What Do You REALLY Mean';  -- 1.000 identical to Pray, What Do You REALLY Mean
delete from sean_chunks where source_type='essay' and source_title='Pythagoras And Eithne copy';  -- 0.988 identical to Pythagoras And Eithne
delete from sean_chunks where source_type='essay' and source_title='7. Shall we dream';  -- 0.991 identical to Shall we dream
delete from sean_chunks where source_type='essay' and source_title='51. Shiva Is at It Again - Thank God! ';  -- 0.992 identical to Shiva Is at It Again - Thank God!
delete from sean_chunks where source_type='essay' and source_title='44. The Birth of Compassion - and Fear';  -- 0.998 identical to The Birth of Compassion - and Fear
delete from sean_chunks where source_type='essay' and source_title='57. The Demythologized Life Is Not Worth Livimg copy';  -- 0.999 identical to The Demythologized Life Is Not Worth Livimg
delete from sean_chunks where source_type='essay' and source_title='66. The Infallibility of Science';  -- 0.999 identical to The Infallibility of Science
delete from sean_chunks where source_type='essay' and source_title='67. The Infallibility of the Bible';  -- 0.999 identical to The Infallibility of the Bible
delete from sean_chunks where source_type='essay' and source_title='53. The Myth of The Given';  -- 0.999 identical to The Myth of The Given
delete from sean_chunks where source_type='essay' and source_title='56. The Religious Dilemma, Fundamentalism or Mysticism (the road less travelled)? copy';  -- 0.999 identical to The Religious Dilemma, Fundamentalism or Mysti
delete from sean_chunks where source_type='essay' and source_title='13. There''s Room on My Cross for Three';  -- 0.981 identical to There's Room on My Cross for Three
delete from sean_chunks where source_type='essay' and source_title=' Trinitarian Spirituality #1 copy';  -- 1.000 identical to Trinitarian Spirituality #1
delete from sean_chunks where source_type='essay' and source_title='42. What Does the Cross Mean in Christian Cosmology?';  -- 0.999 identical to What Does the Cross Mean in Christian Cosmolog
delete from sean_chunks where source_type='essay' and source_title='58. When Intention Becomes Prayer';  -- 0.991 identical to When Intention Becomes Prayer
delete from sean_chunks where source_type='essay' and source_title='49. When We Love to Hate';  -- 0.999 identical to When We Love to Hate
update sean_chunks set source_id='wcTzB5puHg0' where source_type='transcript' and source_title='COJ Retreat - Lecture 7';
update sean_chunks set source_id='H6LrAborOsA' where source_type='transcript' and source_title='Retreat Lecture One Setting Psychology Free';
update sean_chunks set source_id='Lb6vWzBFvlw' where source_type='transcript' and source_title='COJ Retreat - Lecture 4';
update sean_chunks set source_id='J24Rp9ldYJg' where source_type='transcript' and source_title='COJ Retreat - Lecture 1';
update sean_chunks set source_id='fhuNwPHu3xM' where source_type='transcript' and source_title='Retreat Lecture Six Setting Spirituality Free';
update sean_chunks set source_id='HaYRYtjwYYI' where source_type='transcript' and source_title='02-4 A Tour of Jesus’ Parables';
update sean_chunks set source_id='_Cvp522wuvk' where source_type='transcript' and source_title='COJ Retreat - Lecture 5';
update sean_chunks set source_id='z95vj8_1qf0' where source_type='transcript' and source_title='COJ Retreat - Lecture 6';
update sean_chunks set source_id='IKej8j8D-4c' where source_type='transcript' and source_title='';
update sean_chunks set source_id='FqGciYw93P4' where source_type='transcript' and source_title='COJ Retreat - Lecture 3';
update sean_chunks set source_id='QKcmTYNxTcw' where source_type='transcript' and source_title='COJ Retreat - Lecture 2';
update sean_chunks set source_date='2020' where source_type='transcript' and source_title='Retreat Lecture 4 Spirituality beyond Gender';  -- year only (no day known)
update sean_chunks set source_title='Bealtaine – Celts and Christa Consciousness', source_date='2022-05-01' where source_type='transcript' and source_title='5-1 Bealtaine – Celts and Christa Consciousness';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Jesus The Final Lap of That Incarnation', source_date='2022-04-17' where source_type='transcript' and source_title='4-17 Jesus The Final Lap of That Incarnation';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2025' where source_type='transcript' and source_title='COJ Retreat - Lecture 7';  -- year only (no day known)
update sean_chunks set source_date='2021' where source_type='transcript' and source_title='COJ Retreat, Session 2 Sources of Evil - My Theory';  -- year only (no day known)
update sean_chunks set source_date='2023' where source_type='transcript' and source_title='COJ Retreat Lecture Seven “Homo Christus”';  -- year only (no day known)
update sean_chunks set source_date='2023' where source_type='transcript' and source_title='Companions on the Journey aka Warriors on the Way';  -- year only (no day known)
update sean_chunks set source_title='Theories of Creation – A Recap' where source_type='transcript' and source_title='Theories of Creation – A Recap Final Draft';  -- Final Draft
update sean_chunks set source_date='2022' where source_type='transcript' and source_title='Retreat Lecture One Setting Psychology Free';  -- year only (no day known)
update sean_chunks set source_date='2023' where source_type='transcript' and source_title='COJ Retreat Lecture Five “Setting Science Free”';  -- year only (no day known)
update sean_chunks set source_date='2025' where source_type='transcript' and source_title='COJ Retreat - Lecture 4';  -- year only (no day known)
update sean_chunks set source_title='Why in God’s Name Did You Come to Earth', source_date='2022-06-18' where source_type='transcript' and source_title='6-18 Why in God’s Name Did You Come to Earth';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2021' where source_type='transcript' and source_title='COJ Retreat, Session 1 Sources of Evil – Former Explanations';  -- year only (no day known)
update sean_chunks set source_title='God Accused of Crimes Against Humanity-The Prosecution', source_date='2022-01-02' where source_type='transcript' and source_title='1-2 God Accused of Crimes Against Humanity-The Prosecution';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2025' where source_type='transcript' and source_title='COJ Retreat - Lecture 1';  -- year only (no day known)
update sean_chunks set source_title='God Accused of Crimes Against Humanity – The Defense, Part II', source_date='2022-01-16' where source_type='transcript' and source_title='1-16 God Accused of Crimes Against Humanity – The Defense, Part II';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Some Theories of “Creation” – Part II – The Scientific Version' where source_type='transcript' and source_title='Some Theories of “Creation” – Part II – The Scientific Version Final Draft';  -- Final Draft
update sean_chunks set source_date='2022' where source_type='transcript' and source_title='Retreat Lecture Six Setting Spirituality Free';  -- year only (no day known)
update sean_chunks set source_title='Crossing the Veil – From Heaven to Earth and Back Again' where source_type='transcript' and source_title='Crossing the Veil – From Heaven to Earth and Back Again Final Draft';  -- Final Draft
update sean_chunks set source_title='Our Mission Rebuilding God’s Body', source_date='2022-07-10' where source_type='transcript' and source_title='7-10 Our Mission Rebuilding God’s Body';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2020' where source_type='transcript' and source_title='Retreat Lecture 2 Celtic Christianity';  -- year only (no day known)
update sean_chunks set source_title='A Community Pregnant with the Future', source_date='2022-03-06' where source_type='transcript' and source_title='3-6 A Community Pregnant with the Future';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Amazing Grace – Adventure and Return', source_date='2024-10-06' where source_type='transcript' and source_title='10-6 Amazing Grace – Adventure and Return Final Draft';  -- date from M-D prefix, M-D prefix, Final Draft
update sean_chunks set source_title='Ask an Irishman a Question and See What Happens!' where source_type='transcript' and source_title='Ask an Irishman a Question and See What Happens!(1)';  -- drop "(1)"
update sean_chunks set source_title='Envisioning a Spirit-Filled World', source_date='2022-03-20' where source_type='transcript' and source_title='3-20 Envisioning a Spirit-Filled World';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Do You Have a Minute', source_date='2022-02-13' where source_type='transcript' and source_title='2-13 Do You Have a Minute';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Are You Ready for The Future', source_date='2022-05-29' where source_type='transcript' and source_title='5-29 Are You Ready for The Future';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2024' where source_type='transcript' and source_title='COJ Retreat Lecture 7';  -- year only (no day known)
update sean_chunks set source_title='A Tour of Jesus’ Parables', source_date='2024-02-04' where source_type='transcript' and source_title='02-4 A Tour of Jesus’ Parables';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2023' where source_type='transcript' and source_title='COJ Retreat Lecture Two “Incarnation Here I Am, Lord”';  -- year only (no day known)
update sean_chunks set source_date='2025' where source_type='transcript' and source_title='COJ Retreat - Lecture 5';  -- year only (no day known)
update sean_chunks set source_title='Archetypes as the Blueprints for Incarnation', source_date='2022-08-07' where source_type='transcript' and source_title='8-7 Archetypes as the Blueprints for Incarnation';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Thin Places – Piercing the Veil', source_date='2024-11-03' where source_type='transcript' and source_title='11-3 Thin Places – Piercing the Veil Final Draft';  -- date from M-D prefix, M-D prefix, Final Draft
update sean_chunks set source_title='The Mystical Message of The “Our Father”', source_date='2022-10-09' where source_type='transcript' and source_title='10-9 The Mystical Message of The “Our Father”';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='2010-12-05' where source_type='transcript' and source_title='2010-12-05 (1)';  -- drop "(1)"
update sean_chunks set source_title='Who Am I and Why Am I Here', source_date='2022-08-10' where source_type='transcript' and source_title='8-10 Who Am I and Why Am I Here';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Karma and Original Sin', source_date='2020-01-19' where source_type='transcript' and source_title='1-19 Karma and Original Sin';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2020' where source_type='transcript' and source_title='Retreat Lecture 3 Rediscovering the Feminine Face of God';  -- year only (no day known)
update sean_chunks set source_date='2020' where source_type='transcript' and source_title='Retreat Lecture 1 Celtic Spirituality before Christianity';  -- year only (no day known)
update sean_chunks set source_title='The Rosary and Devotion to Mother Mary', source_date='2024-12-01' where source_type='transcript' and source_title='12-1 The Rosary and Devotion to Mother Mary Final Draft';  -- date from M-D prefix, M-D prefix, Final Draft
update sean_chunks set source_title='Chaucer Time and Tide Wait for No Man.', source_date='2022-02-20' where source_type='transcript' and source_title='2-20 Chaucer Time and Tide Wait for No Man.';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2025' where source_type='transcript' and source_title='COJ Retreat - Lecture 6';  -- year only (no day known)
update sean_chunks set source_title='Cooking up A Reincarnational Cosmology!', source_date='2020-01-12' where source_type='transcript' and source_title='1-12 Cooking up A Reincarnational Cosmology!';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2020' where source_type='transcript' and source_title='Retreat Lecture 5 The Ascension Project – Individual Journey';  -- year only (no day known)
update sean_chunks set source_title='Dismantling and Re-Assembling the Cross of Jesus', source_date='2022-11-06' where source_type='transcript' and source_title='11-6 Dismantling and Re-Assembling the Cross of Jesus';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='The Way of the Mystic', source_date='2022-09-11' where source_type='transcript' and source_title='9-11 The Way of the Mystic';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2023' where source_type='transcript' and source_title='COJ Retreat Lecture Four “The Science of Spirituality”';  -- year only (no day known)
update sean_chunks set source_date='2024' where source_type='transcript' and source_title='COJ Retreat Lecture 4';  -- year only (no day known)
update sean_chunks set source_title='“Thin Places” and Piercing the Veil' where source_type='transcript' and source_title='“Thin Places” and Piercing the Veil Final Draft';  -- Final Draft
update sean_chunks set source_title='God Accused of Crimes Against Humanity – The Defense, Part 1', source_date='2022-01-09' where source_type='transcript' and source_title='1-9 God Accused of Crimes Against Humanity – The Defense, Part 1';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2020' where source_type='transcript' and source_title='Retreat Lecture 6 The Ascension Project - Cosmic Journey';  -- year only (no day known)
update sean_chunks set source_title='Great Reset or Great Awakening', source_date='2022-05-15' where source_type='transcript' and source_title='5-15 Great Reset or Great Awakening';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='The Warrior Spirit in Hurling Exploring the Multifaceted Dimensions of Sport' where source_type='transcript' and source_title='The Warrior Spirit in Hurling Exploring the Multifaceted Dimensions of Sport Final Draft';  -- Final Draft
update sean_chunks set source_date='2024' where source_type='transcript' and source_title='COJ Retreat Lecture 6';  -- year only (no day known)
update sean_chunks set source_title='2011-01-30' where source_type='transcript' and source_title='2011-01-30 (1)';  -- drop "(1)"
update sean_chunks set source_title='Fifty Years as a Priest', source_date='2022-06-05' where source_type='transcript' and source_title='6-5 Fifty Years as a Priest';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Exegeting the Hail Mary', source_date='2024-12-08' where source_type='transcript' and source_title='12-8 Exegeting the Hail Mary Final Draft';  -- date from M-D prefix, M-D prefix, Final Draft
update sean_chunks set source_date='2022' where source_type='transcript' and source_title='Retreat Lecture Two Setting God Free - The Prosecution I';  -- year only (no day known)
update sean_chunks set source_date='2022' where source_type='transcript' and source_title='Retreat Lecture Three Setting God Free - The Prosecution II';  -- year only (no day known)
update sean_chunks set source_date='2021' where source_type='transcript' and source_title='COJ Retreat, Session 5 Awakening Working in the Trenches';  -- year only (no day known)
update sean_chunks set source_title='Translating God’s ‘Plan’ into Human Endeavors', source_date='2022-08-21' where source_type='transcript' and source_title='8-21 Translating God’s ‘Plan’ into Human Endeavors';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2021' where source_type='transcript' and source_title='COJ Retreat, Session 4 Some Other Consequences of Evil';  -- year only (no day known)
update sean_chunks set source_date='2021' where source_type='transcript' and source_title='COJ Retreat, Session 6 Awakening Working in the Heavens';  -- year only (no day known)
update sean_chunks set source_date='2023' where source_type='transcript' and source_title='COJ Retreat Lecture One “Language The Move from Homo Sapiens to Homo Sapiens Sapiens”';  -- year only (no day known)
update sean_chunks set source_title='The Dance of Incarnation and Evolution', source_date='2022-07-24' where source_type='transcript' and source_title='7-24 The Dance of Incarnation and Evolution';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='What Are You Trying to Say', source_date='2022-09-25' where source_type='transcript' and source_title='9-25 What Are You Trying to Say';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='What Do I Mean by “A Pre-Conception Contract”', source_date='2022-07-17' where source_type='transcript' and source_title='7-17 What Do I Mean by “A Pre-Conception Contract”';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Lecture Four – Who is My Neighbor?', source_date='2019-03-18' where source_type='transcript' and source_title='';  -- title+date from its own header
update sean_chunks set source_date='2023' where source_type='transcript' and source_title='COJ Retreat Lecture Three “Setting Spirituality Free”';  -- year only (no day known)
update sean_chunks set source_title='Choosing the Security of Tyranny Over the Responsibilities of Freedom', source_date='2022-01-30' where source_type='transcript' and source_title='1-30 Choosing the Security of Tyranny Over the Responsibilities of Freedom';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='A Synopsis of My Personal Cosmology – Part I', source_date='2023-12-03' where source_type='transcript' and source_title='12-3 A Synopsis of My Personal Cosmology – Part I';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='If Moses Didn’t Exist, Was Jesus Fooled', source_date='2022-08-14' where source_type='transcript' and source_title='8-14 If Moses Didn’t Exist, Was Jesus Fooled';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2021' where source_type='transcript' and source_title='COJ Retreat, Session 3 Consequences of Evil';  -- year only (no day known)
update sean_chunks set source_title='Telepathy and the Tower of Babel', source_date='2022-09-04' where source_type='transcript' and source_title='9-4 Telepathy and the Tower of Babel';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='My Vision for America in 2020', source_date='2020-01-05' where source_type='transcript' and source_title='1-5 My Vision for America in 2020';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2024' where source_type='transcript' and source_title='COJ Retreat Lecture 3';  -- year only (no day known)
update sean_chunks set source_date='2025' where source_type='transcript' and source_title='COJ Retreat - Lecture 3';  -- year only (no day known)
update sean_chunks set source_date='2022' where source_type='transcript' and source_title='Retreat Lecture Five Setting God Free - The Defense II';  -- year only (no day known)
update sean_chunks set source_date='2024' where source_type='transcript' and source_title='COJ Retreat Lecture 5';  -- year only (no day known)
update sean_chunks set source_title='Giving Birth to Tomorrow', source_date='2022-03-13' where source_type='transcript' and source_title='3-13 Giving Birth to Tomorrow';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Some Theories of “Creation” – Part I – The Biblical Version' where source_type='transcript' and source_title='Some Theories of “Creation” – Part I – The Biblical Version Final Draft';  -- Final Draft
update sean_chunks set source_title='The Cycle of Christ & Christa Consciousness', source_date='2022-05-08' where source_type='transcript' and source_title='5-8 The Cycle of Christ & Christa Consciousness';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Twice Upon a Time', source_date='2022-02-06' where source_type='transcript' and source_title='2-6 Twice Upon a Time';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2022' where source_type='transcript' and source_title='Retreat Lecture Four Setting God Free - The Defense I';  -- year only (no day known)
update sean_chunks set source_title='Illness and Healing Part II – How Healing', source_date='2024-08-18' where source_type='transcript' and source_title='8-18 Illness and Healing Part II – How Healing';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Who’s Praying to Whom', source_date='2022-10-02' where source_type='transcript' and source_title='10-2 Who’s Praying to Whom';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='The Last Week of Jesus Life Part II Good Friday & Easter Sunday', source_date='2022-04-10' where source_type='transcript' and source_title='4-10 The Last Week of Jesus Life Part II Good Friday & Easter Sunday';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_title='Exegeting the 20 Mysteries of the Rosary' where source_type='transcript' and source_title='Exegeting the 20 Mysteries of the Rosary Final Draft';  -- Final Draft
update sean_chunks set source_date='2023' where source_type='transcript' and source_title='COJ Retreat Lecture Six “Bring on the Mysticists”';  -- year only (no day known)
update sean_chunks set source_date='2025' where source_type='transcript' and source_title='COJ Retreat - Lecture 2';  -- year only (no day known)
update sean_chunks set source_title='2010-10-03' where source_type='transcript' and source_title='2010-10-03 (1)';  -- drop "(1)"
update sean_chunks set source_title='A Review of Marian Devotion' where source_type='transcript' and source_title='A Review of Marian Devotion Final Draft';  -- Final Draft
update sean_chunks set source_date='2024' where source_type='transcript' and source_title='COJ Retreat Lecture 1';  -- year only (no day known)
update sean_chunks set source_title='The Last Week of Jesus Life Part I Palm Sunday & Holy Thursday', source_date='2022-04-03' where source_type='transcript' and source_title='4-3 The Last Week of Jesus Life Part I Palm Sunday & Holy Thursday';  -- date from M-D prefix, M-D prefix
update sean_chunks set source_date='2024' where source_type='transcript' and source_title='COJ Retreat Lecture 2';  -- year only (no day known)
update sean_chunks set source_title='Jon Smith, Do You Really Think You''re Hamlet?' where source_type='essay' and source_title='28. Jon Smith, Do You Really Think You''re Hamlet?';
update sean_chunks set source_title='Have You Time for A Think?' where source_type='essay' and source_title='59. Have You Time for A Think?';
update sean_chunks set source_title='Celtic Spirituality The Arrival of Christianity' where source_type='essay' and source_title='17. Celtic Spirituality The Arrival of Christianity';
update sean_chunks set source_title='Fallen Comrade' where source_type='essay' and source_title='Fallen Comrade ';
update sean_chunks set source_title='The Infallibillity of the mass media' where source_type='essay' and source_title='65. The Infallibillity of the mass media';
update sean_chunks set source_title='Long version' where source_type='essay' and source_title='1. Long version';
update sean_chunks set source_title='The Infant of Now' where source_type='essay' and source_title='The Infant of Now ';
update sean_chunks set source_title='2021 Version' where source_type='essay' and source_title='2021 Version copy';
update sean_chunks set source_title='Transfiguration - Then and Now' where source_type='essay' and source_title='Transfiguration - Then and Now ';
update sean_chunks set source_title='Mary and Joseph and the Baby' where source_type='essay' and source_title='30. Mary and Joseph and the Baby';
update sean_chunks set source_title='In Whose Computer Game Are We Living?' where source_type='essay' and source_title='In Whose Computer Game Are We Living? copy';
update sean_chunks set source_title='From Source to Soul, to Ego and Back - Essay One' where source_type='essay' and source_title='60. From Source to Soul, to Ego and Back - Essay One';
update sean_chunks set source_title='Storytellers, Artists and Dreamers' where source_type='essay' and source_title='69. Storytellers, Artists and Dreamers';
update sean_chunks set source_title='A Brief History of Sin' where source_type='essay' and source_title=' A Brief History of Sin';
update sean_chunks set source_title='The True Lineage of the Avatars' where source_type='essay' and source_title='36. The True Lineage of the Avatars';
update sean_chunks set source_title='Nurturing 2016' where source_type='essay' and source_title='3. Nurturing 2016';
update sean_chunks set source_title='Original version' where source_type='essay' and source_title='1. Original version';
update sean_chunks set source_title='The Gravity of A Scrub Oak' where source_type='essay' and source_title='The Gravity of  A Scrub Oak';
update sean_chunks set source_title='Evil 401 - A Brief History of Sin' where source_type='essay' and source_title='11. Evil 401 - A Brief History of Sin';
update sean_chunks set source_title='Evil 301 - Gethsemane Revisited' where source_type='essay' and source_title='10. Evil 301 - Gethsemane Revisited';
update sean_chunks set source_title='An Ordinary Walk' where source_type='essay' and source_title='An Ordinary Walk copy';
update sean_chunks set source_title='Celtic Spirituality 301 - The Leaven and the Diaspora' where source_type='essay' and source_title='Celtic Spirituality 301 - The Leaven and the Diaspora ';
update sean_chunks set source_title='What is Alive?' where source_type='essay' and source_title='52. What is Alive?';
update sean_chunks set source_title='Reincarnation, Amnesia and Prejudice - Kissin’ Cousins' where source_type='essay' and source_title='26. Reincarnation, Amnesia and Prejudice - Kissin’ Cousins';
update sean_chunks set source_title='Chepkelyon Sogol' where source_type='essay' and source_title='Chepkelyon Sogol ';
update sean_chunks set source_title='Short Version' where source_type='essay' and source_title='2. Short Version';
update sean_chunks set source_title='Celtic Spirituality 101 - Before the Time of Christ' where source_type='essay' and source_title='Celtic Spirituality 101 -  Before the Time of Christ';
update sean_chunks set source_title='Blog version' where source_type='essay' and source_title='2. Blog version';
update sean_chunks set source_title='The Resurrection of Jesus - Fact, Reality or Truth?' where source_type='essay' and source_title='12. The Resurrection of Jesus - Fact, Reality or Truth?';
update sean_chunks set source_title='Children - Mini-mystics Until We "Educate" Them' where source_type='essay' and source_title='15. Children - Mini-mystics Until We "Educate" Them';
update sean_chunks set source_title='Angel on Sale' where source_type='essay' and source_title='Angel on Sale copy';
update sean_chunks set source_title='Celtic Spirituality Before the Time of Christ' where source_type='essay' and source_title='16. Celtic Spirituality Before the Time of Christ';
update sean_chunks set source_title='I am the Way' where source_type='essay' and source_title='70. I am the Way';
update sean_chunks set source_title='How Would You Like to Be Perfect?' where source_type='essay' and source_title='32. How Would You Like to Be Perfect?';
update sean_chunks set source_title='Evil 501 - Temptation, the Royal Road to Enlightenment' where source_type='essay' and source_title='14. Evil 501 - Temptation, the Royal Road to Enlightenment';
update sean_chunks set source_title='Divinity 201 - A Sensible God' where source_type='essay' and source_title='21. Divinity 201 - A Sensible God';
update sean_chunks set source_title='Unless the Earth is born again...' where source_type='essay' and source_title='64. Unless the Earth is born again...';
update sean_chunks set source_title='And God Saw That It Was Good' where source_type='essay' and source_title='29. And God Saw That It Was Good';
update sean_chunks set source_title='Palm Sunday' where source_type='essay' and source_title='68. Palm Sunday';
update sean_chunks set source_title='From Source, to Soul, to Ego and Back – Essay Four' where source_type='essay' and source_title='From Source, to Soul, to Ego and Back – Essay Four copy';
update sean_chunks set source_title='Celtic Spirituality The Leaven and the Diaspora' where source_type='essay' and source_title='18. Celtic Spirituality The Leaven and the Diaspora';
update sean_chunks set source_title='Happy Birthday to Me' where source_type='essay' and source_title='Happy Birthday to Me copy';
update sean_chunks set source_title='What Is Intelligent?.' where source_type='essay' and source_title='54. What Is Intelligent?.';
update sean_chunks set source_title='Sleepers, Bodhisattvas and Mysticists' where source_type='essay' and source_title='19. Sleepers, Bodhisattvas and Mysticists ';

-- Cached answers hold the old titles and may point at deleted chunks; let them regenerate.
delete from ask_cache;

commit;

-- Follow-up, same cleanup: this "transcript" is one line long — the ingest header and
-- nothing else, so the .docx behind it never yielded any text. It can only ever be
-- cited as an empty source. The video (QMFYH_8-OQM) is still on the channel, so the
-- talk can be transcribed and re-uploaded through the admin panel.
delete from sean_chunks
where source_type = 'transcript'
  and source_title = 'My Twice-Excommunicated Grandfather and Me';
