# 10 · Harvesting and robotics

The hardest job at harvest is picking ripe fruit selectively and detaching it without bruising, which is why harvesting robots long failed to leave the laboratory. In a review published in 2014, the **50** robots examined had an average harvest success of **66%** and took **33** seconds per fruit. With a pepper-harvesting robot tested in a commercial greenhouse, success turned out to depend heavily on whether the crop was grown to suit it, and according to a 2022 review, widespread use in orchards is still not in sight. Most published work from Türkiye is at the stage of recognising fruit in images; the only robot prototype that picked fruit and had its success measured was tested on potted trees.

## What it does

Harvesting is two different worlds of machinery. In grain, a combine harvests the whole field in one pass. In fruit and vegetables, the crop does not ripen all at once and harvesting is selective: for high-value crops such as apples, tomatoes and broccoli this work is still mainly done by hand, and it is one of the most labour-intensive and expensive tasks in agriculture. Labour shortage is one of the reasons for the interest in robots.

A selective harvesting robot has to do three things at once: recognise the fruit in the camera image and locate it, reach it with its arm through leaves and branches, and detach it without damage. AI comes in at the first task, recognising fruit in images. The difficulty lies in an environment that is foreign to a robot: variation from plant to plant, incomplete information, and safety.

[[gorsel:b10-sweeper-biber-hasat-robotunun-uc]]

## What the field says

Bac and colleagues (2014) compared harvesting robots developed for high-value crops on the same measures:

| Measure (average of 50 robots) | Value |
|---|---|
| Locating the fruit | **85%** |
| Detachment | **75%** |
| Harvest (the whole task) | **66%** |
| Fruit damage | **5%** |
| Peduncle damage | **45%** |
| Time per fruit | **33** seconds |

The fastest was a kiwi robot: **1** second. But the review's main finding lies elsewhere: the performance of harvesting robots had not improved in the past three decades, and none of the robots examined had been commercialised. The authors' first recommendation was therefore to simplify the task.

The pepper-harvesting robot SWEEPER showed what that recommendation means in practice (Arad and colleagues, 2020). The robot was tested on **262** fruits over four weeks in a commercial greenhouse. Picking one fruit took **24** seconds on average, about half of it logistics; in the laboratory, running the arm faster brought this down to **15** seconds. Harvest success was **61%** when the crop was grown in the conditions best suited to the robot, and **18%** under the greenhouse's usual conditions. The authors' conclusion: success in robotic harvesting depends on finding crop conditions and varieties that suit the robot.

[[gorsel:b10-sweeper-biber-hasat-robotu]]

[[grafik:b10-sweeper-kosullar]]

Zhou and colleagues' 2022 review examines why, despite significant progress in the field, existing robots still perform inadequately.

## Where AI stands

AI's contribution is the robot's eye: finding the fruit in a camera image and judging its ripeness. But the ranking in the review suggests the bottleneck is the hand, not the eye: locating (**85%**) succeeds more often than detaching (**75%**), and detaching more often than the whole harvest (**66%**). The pepper robot's drop to **18%** in the usual greenhouse says the same: unless leaves, branches and fruit are arranged to suit the robot, a better eye is not enough on its own.

[[grafik:b10-hasat-robotu-basamaklari]]

## Türkiye

On the machinery side, harvesting in Türkiye rests on conventional mechanisation. According to the ministry's data there were **1,610,133** tractors and **21,116** combine harvesters in 2025; **49.3%** of the combines were 10 years old or younger, and **71%** of the tractors had 35-70 horsepower.

The 2027 Programme writes that the small-scale, fragmented and scattered land structure of holdings makes effective use of mechanisation and modern production techniques harder. A rural development decision of December 2025 and a communiqué of April 2026 also aim to spread robotics and automation technologies; grants cover **50-70%** of the project amount, depending on the type of investment.

[[gorsel:b10-parcali-arazi-yapisi-burdur-yesilova]]

On the research side, in two 2024 studies, one of them with co-authors, Kahya of Tekirdağ Namık Kemal University trained deep-learning object-recognition models for harvesting eggplant and courgette. What was measured is the models' success in recognising fruit in validation images — not whether a robot detached fruit in the field. Gündüz, Dersuneli and Kutlu (2024) of İskenderun Technical University, meanwhile, developed a kumquat-harvesting robot prototype with a **6**-axis arm and a vacuum gripper: on potted kumquat trees its object-detection success was **93%** and its harvest success **75%**. No trial in which a harvesting robot picked fruit in a field or greenhouse in Türkiye and had its success measured has yet been published. An autonomous greenhouse robot that will also be able to harvest, meanwhile, is being developed in a project that started with TÜBİTAK support in 2026.

[[gorsel:b10-yolov5-ile-serada-kabak-tanima]]