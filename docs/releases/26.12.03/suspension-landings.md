# When the wheels kick forwards on landing / 飞跳落地时，车轮为什么前后晃

[English](#english) | [简体中文](#简体中文)

## English

### The gravel-to-tarmac jump

At Motorsports Playground the RX1’s wheels would kick forwards as the car landed on tarmac, then swing back in the arches. It was easy to see in slow motion and much less obvious if I lifted before landing. On WRC17 there was a particularly clear right-front kick around 1:24.6 in the replay. The wheel speed dropped sharply as the tyre took load, and the toe angle swung through zero.

I recorded four RX1 passes at 500 Hz. On the two full-throttle passes the car was doing 125–130 km/h and the right-front tyre was spinning 58–59 km/h faster than its speed along the ground. The wheel centre moved forwards **20.6 and 23.6 mm** relative to the floor in the first 32 ms. On the same frames the rim centre moved another 3 mm relative to the axle, and the bottom of the tyre deflected another 4–5 mm relative to the moving rim. Together those movements account for the kick visible in slow motion. The third run landed in a grassy rut, so I kept it separate. On the fourth, with the throttle lifted, the right-front wheel was about 5 km/h *slower* than the ground and its first forward kick was only 0.13 mm.

### What set the wheel moving

I repeated the jump on BeamNG’s native physics bench with the steering, landing attitude, wheel speed and drive torque under separate control. The first test series covered 25 conditions, including slow and fast landings, one side touching first, sideways landings onto the tyre shoulder, steering input and vertical drops. Physics ran at 2,000 Hz and the recorder sampled every 2 ms. I measured each wheel from its own first contact.

At about 117 km/h, with zero drive torque, the RX1 right-front wheel swung **8.6 mm** fore and aft when the tyre was only 1.9 km/h overspeed. With 61.1 km/h overspeed it swung **33.7 mm** over the same first 150 ms. Applying drive torque after contact could also increase the swing with the initial speeds nearly matched. That explained why lifting helped and why it was still possible to reproduce the kick with the driveline unloaded. Halving the helper spring rate or softening the rebound stops individually did little to the first kick. Adding damping directly to the strut changed the vertical landing response much more than I wanted. After isolating the stops, I put 2,000 N·s/m back into the hydraulic rebound stops at both ends. WRC17 tarmac uses 4,000 N·s/m and WRC17 gravel, Rally1 gravel and RX1 use 3,000 N·s/m.

I also ran the stock Sunburst Amateur Rally, BX and Vivace through the same high-mismatch test. Their right-front swings were 17.5, 18.2 and 24.9 mm. The Sunburst actually had slightly more measured droop than the WRC17 in the lift test. Short travel alone was a poor explanation for how quickly its wheel settled. The visible arm and strut pickups on the Fiesta WRC and Puma Rally1 models from EA SPORTS WRC also gave me layouts to compare. Those meshes show where the parts sit. The stiffness comparisons below come from the BeamNG tests.

### Where the Astral was giving way

I followed the load from the inner lower-arm pivots, through the lower ball joint (`h1`), to the middle of the two wheel-axis nodes. In the early RX1 high-mismatch test, the right-front ball joint moved 15.8 mm forwards relative to the inner pivots at the first peak. The axle moved a further 4.9 mm relative to the ball joint. On the right rear those figures were **11.5 and 14.1 mm**. Stiffening the arm could only address part of what was happening at the back.

Part of that 14.1 mm came from the upright rotating about the ball joint. The upright also changed shape. In a later test the two links from the rear brake reaction point (`rh5`) to the strut shortened by 1.62 mm on one side of the triangle and lengthened by 1.51 mm on the other. Their front equivalents changed by −0.45 and +0.03 mm. This gave us a specific part of the rear upright to brace.

### Changes to the suspension

1. **Damp the swing at the lower ball joints.** The existing longitudinal beams at `fh1` and `rh1` went from 500 to 1,000 N·s/m, with zero spring rate. The hub-to-axle beams kept their 6,501,000 N/m rate and went from 100 to 150 N·s/m. I tried extra axle-to-floor damping and moving the outer tie-rod pickups. They helped in some tests, but the extra floor connection gave the wheel a load path outside the upright and moving the pickups mainly changed toe. On the front arm, adding 12.5% stiffness to both legs reduced the median wheel swing by just 0.50 mm. Adding the same percentage to the mounts saved 0.21 mm. I kept the front inner pivots in place and stopped increasing stiffness when a held node-grabber pull produced sustained oscillation at the mounts.

2. **Give the strut more leverage over the upright.** Moving both rear guide points together did little. Increasing the distance between them helped whether I raised the upper guide or lowered the bottom of the strut. I raised `fh2` and `rh2` about 30 mm along the strut and moved both front spring-seat nodes up about 20 mm to retain clearance. I updated the spring workbook and moved the corresponding front lip and rear diffuser reference nodes with their guides. The front and rear brake reaction points (`fh5/rh5`) also moved 20 mm inboard.

3. **Revise the lower arm and the links that control toe.** I tried moving the rear inner pivot (`rx2`) backwards. For the fitted arrangement I moved the *forward* inner pivot (`rx1`) 52 mm forwards and 3 mm up. On the RX1 this opened the rear arm from about 32.0° to 36.3° in plan view while keeping the side-view pivot inclination within 0.06° of its previous value. I removed the two cross-car braces from these pivots and set the front steering rods and rear toe links to 15,001,000 N/m, with 600 N·s/m damping at the front and 1,500 at the rear.

4. **Move each rear strut 30 mm outwards.** I moved the top mount and the lower assembly together. On the RX1 this step alone reduced the brake reaction point’s initial forward movement from 11.10 to 8.29 mm, and on WRC17 Finland from 7.77 to 5.96 mm. In the straight vertical drops the maximum rear damper compression changed by at most 1.06 mm. Under 450 Nm of drive torque per rear wheel, the extra squat relative to coasting differed by less than 0.05 mm between layouts.

5. **Brace each upright locally.** Each front upright gained a 15,000 N·m/rad torsion bar from the inner axle node through `fh1` and `fh2` to the outer axle node. On the rear, the effective route ran through `rh5 → rh1 → rs2 → rh2`. It acts within one wheel assembly and resists the twist measured at the brake reaction point. I fitted 50,100 N·m/rad per side. In a test with just this rear bar switched off and on, the RX1 right-rear axle’s initial movement relative to the ball joint fell from 8.35 to 3.86 mm. WRC17 Gravel Finland went from 5.61 to 3.05 mm. I also tried moving the whole strut 165 mm forwards to put its lower end ahead of the axle, like the front suspension. That took the RX1 rear axle’s first movement from 3.86 to 9.96 mm and made the spring intersect the cage in the model. The fitted rear struts keep their fore-and-aft position. In driving I also noticed less rear-wheel shudder when pulling the handbrake in a straight line.

### The same landing before and after

I reran the complete cars with their original setups, first from the revision before this suspension work (`a3a01ae`), then with the finished suspension and recalibrated camber spacers. Both versions started at 118 km/h and landed on level tarmac from a 1.3 m release height, with zero steering input, braking or drive torque at the wheels. At contact the circumferential speed of the right tyres exceeded their ground speed by about 61–62 km/h.

| Car and wheel | First forward movement of axle relative to ball joint, mm | Fore-and-aft swing of wheel centre relative to body, mm |
|---|---:|---:|
| RX1 right front | 4.58 → 1.58 | 35.96 → 29.02 |
| RX1 right rear | 12.98 → 3.84 | 48.54 → 34.24 |
| WRC17 Gravel Finland right front | 4.27 → 1.94 | 41.54 → 35.88 |
| WRC17 Gravel Finland right rear | 8.12 → 3.05 | 42.48 → 33.92 |

The first column takes a reading at the wheel centre’s first forward peak, 18–22 ms after contact. The second takes the full peak-to-peak movement over 150 ms, including the swing back. All eight wheels showed less travel in that second measurement. At the right rear the reduction was **29% on RX1 and 20% on WRC17 Finland**. Earlier trials also showed why I kept testing sideways landings. A stiffer 60,000 N·m/rad rear bar helped straight landings but increased the RX1 left-rear swing in a heavily rolled, sideways touchdown.

I checked vertical response separately by dropping the complete cars straight down from 0.62 and 1.30 m. Across both cars, both heights and all four corners, maximum damper compression in the first 300 ms differed from the old cars by at most **1.98 mm**. On the higher drop the difference stayed within 0.90 mm.

### Restoring the alignment

The new hardpoints changed both the camber at zero spacer and the angle gained per click. On the RX1 rear axle, each 0.4 mm click had previously given about 0.25°. After the geometry change it gave only 0.19°. On WRC17, gravel and tarmac needed zero-point corrections in opposite directions. I recalibrated the offset and multiplier in all 32 left/right camber beam formulas across the eight suspension sets and retained the RX3’s separate left and right offsets.

On a straight, level coast at 15 km/h, **all 22 presets recovered their previous camber to within 0.02° per wheel** at their saved spacer settings. RX1 now reads about −1.61° front and −1.51° rear. With another 60 mm of wheel compression, its rear gains 0.025° less negative camber than before. WRC17 Finland gains 0.071° less and WRC17 Tarmac Balanced 0.136° less. Those are changes to the camber curve through bump. Existing setups can keep their camber spacer settings.

[Back to the release notes](./26.12.03.en-US.md#suspension)

## 简体中文

### 从砂石起跳，落到柏油

在 Motorsports Playground 开 RX1，从砂石跳台落到柏油时，慢动作里能看到车轮在轮拱里先向前窜，再向后摆。落地前收油，晃动会轻很多。WRC17 的一段回放里也有类似现象。在约 1 分 24.6 秒处，右前轮吃上载荷，轮速急降，紧接着前束从一个方向摆到另一个方向。

我用 500 Hz 记录器跑了四遍 RX1。两次全油门落地时车速为 125～130 km/h，右前胎面的圆周速度比轮心沿滚动方向的地速快了 58～59 km/h。接地后 32 毫秒，轮心已经分别相对底板前移 **20.6 和 23.6 mm**。在同一帧，轮圈中心相对轮轴又多移了约 3 mm。把轮圈当作刚体算出胎面应在的位置，实际胎面底部还多移了 4～5 mm。慢动作里看到的晃动包含这三部分。第三遍落进草坑，单独记录。第四遍提前收油，右前轮比地速慢约 5 km/h，轮心第一次前移只剩 0.13 mm。

### 轮子为什么会晃

在 BeamNG 原生物理台架上，我把轮速、驱动扭矩、转向和落地姿态分开控制。第一轮覆盖 25 种工况，包括快慢两种车速、单侧先落、横滑时胎肩先着地、带方向落地和纯垂直落地。物理以 2000 Hz 运行，每 2 毫秒记录一次，每个车轮都从自己首次接地的那一刻开始计时。

约 117 km/h、轮端驱动扭矩为零时，RX1 右前轮只比地速快 1.9 km/h，头 150 毫秒内的前后摆幅为 **8.6 mm**。把轮速差加到 61.1 km/h，摆幅就增至 **33.7 mm**。先让轮速接近地速，再于着地后施加驱动扭矩，同样会增加摆幅。这解释了为什么收油有帮助，也解释了为什么空挡落地仍然能复现。单独把辅助弹簧刚度减半，或调软回弹限位，对第一次前窜影响很小。直接给支柱加阻尼，反而明显改变了上下跳动。确认限位的影响后，我给前后液压回弹限位加回 2000 N·s/m。WRC17 柏油最终为 4000 N·s/m，WRC17 砂石、Rally1 砂石和 RX1 为 3000 N·s/m。

在同组大轮速差测试里，原厂 Sunburst Amateur Rally、BX 和 Vivace 的右前轮摆幅分别为 17.5、18.2 和 24.9 mm。举升测量时，Sunburst 的下垂行程甚至比 WRC17 略长，单靠行程长短解释不了它为什么能更快收住。我还对照了《EA SPORTS WRC》里 Fiesta WRC 和 Puma Rally1 模型上可辨认的摆臂和支柱连接点。模型用来看各点的布置，下面的刚度和位移数据都来自 BeamNG 台架。

### 前后轴各是哪一段在动

沿着受力方向，可以从下摆臂的两个内支点量到外侧下球头（`h1`），再从下球头量到轮轴中点。早期 RX1 大轮速差落地试验中，右前轮第一次前窜到顶时，下球头相对摆臂内支点前移了 15.8 mm，轮轴相对下球头又前移了 4.9 mm。右后轮的两段分别是 **11.5 和 14.1 mm**。前轴更值得先管摆臂这一段，后轴还要看球头外侧的轮架。

这 14.1 mm 里，有一部分来自整个轮架绕下球头转动。轮架自身也发生了扭曲。后续试验里，从后制动反力点（`rh5`）连向支柱的两根梁，一根缩短 1.62 mm，另一根伸长 1.51 mm。前轮对应两根梁的变化只有 −0.45 和 +0.03 mm。这就找到了后轮架里最值得支撑的位置。

### 最后装车的改动

1. **先让下球头的前后摆动收得更快。** 前后 `fh1/rh1` 原有纵向梁的阻尼从 500 加到 1000 N·s/m，弹性刚度保持为零。轮架到轮轴连接梁的刚度保留 6,501,000 N/m，阻尼从 100 加到 150 N·s/m。我也试过从轮轴直接向底板加阻尼，以及移动拉杆外端。前者让车轮能直接向底板传力，后者主要改变前束。给前摆臂两条腿都加硬 12.5%，轮心摆幅的中位数只减少 0.50 mm，给安装点同样加硬则只减少 0.21 mm。继续加硬后，用节点抓取器持续拉住安装点会出现持续振荡，最后保留了前摆臂内支点的位置和原有刚度。

2. **拉开支柱夹持点的间距。** 在后轴试验里，把两个支撑点一起移动，收益很小。拉开两点距离，无论从上面抬夹持点，还是从下面降筒底，都能减轻首波偏转。正式车沿支柱轴线把前后 `fh2/rh2` 各抬约 30 mm，前弹簧座的 `fcl1/fhe1` 一起上移约 20 mm，给导向点留出间隙。弹簧工作簿同步更新，前唇和后扩散器上与 `h2` 配对的空力节点也跟着移动。前后制动反力点 `fh5/rh5` 各向内移了 20 mm。

3. **打开后摆臂夹角，控制落地时的前束变化。** 我先试了把靠后的内支点 `rx2` 后移。正式车采用的是把靠前的内支点 `rx1` 前移 52 mm、上移 3 mm。RX1 后摆臂的俯视夹角从约 32.0° 增至 36.3°，两内支点连线的侧视倾角和原来相差不到 0.06°。同时移除了从这对支点连到车身另一侧的两根交叉撑。前转向拉杆与后束角杆刚度都定为 15,001,000 N/m，阻尼分别为 600 和 1500 N·s/m。

4. **两侧后支柱各向外移 30 mm。** 上座和下端一起移动。单独比较这一步，RX1 右后制动反力点相对下球头的首次前移从 11.10 降到 8.29 mm，WRC17 芬兰从 7.77 降到 5.96 mm。纯垂直落地时，后减振器最大压缩量的变化不超过 1.06 mm。给每个后轮施加 450 Nm，再减去滑行时的下沉量，两种支柱位置算出的额外下沉只差不到 0.05 mm。

5. **在左右轮架内部各自抗扭。** 前轮架用一根 15,000 N·m/rad 的扭杆，从轮轴内端经过 `fh1`、`fh2` 连到轮轴外端。后轴最有效的接法是 `rh5 → rh1 → rs2 → rh2`，四个点都在同一侧轮架和支柱下端，正好约束制动反力点附近的扭动。后轮每侧最终用 50,100 N·m/rad。在同一副后悬挂上只拆装这根杆，RX1 右后轮轴相对下球头的首波前移从 8.35 降到 3.86 mm，WRC17 芬兰从 5.61 降到 3.05 mm。我还试过把整根后支柱前移 165 mm，让筒底像前悬挂一样落在轮轴前方。RX1 后轮轴的首波前移反而从 3.86 增至 9.96 mm，模型里弹簧也和防滚架相交。正式车保留后支柱原有的前后位置。实际开起来，我还注意到直线拉手刹时后轮前后抖的幅度也小了。

### 旧车和定稿车落同一个跳台

我用改造前的版本（`a3a01ae`）和完成外倾校准的定稿车，各自加载原有预设重跑。台架初始车速 118 km/h，从 1.3 m 高度释放，落到平整柏油上。转向输入、轮端驱动和制动扭矩均为零。两版右侧轮胎在接地前都比地速快约 61～62 km/h。

| 车型与轮位 | 轮轴相对下球头首次前移（mm） | 轮心相对车身的前后峰谷差（mm） |
|---|---:|---:|
| RX1 右前 | 4.58 → 1.58 | 35.96 → 29.02 |
| RX1 右后 | 12.98 → 3.84 | 48.54 → 34.24 |
| WRC17 芬兰砂石右前 | 4.27 → 1.94 | 41.54 → 35.88 |
| WRC17 芬兰砂石右后 | 8.12 → 3.05 | 42.48 → 33.92 |

第一列位移取轮心第一次向前摆到顶的那一帧，在接地后 18～22 毫秒。第二列取头 150 毫秒内的峰谷差，把向后摆的那一下也算进去。这次两台车的八个轮位，第二列都减小了。右后整轮摆幅在 **RX1 上减了 29%，在 WRC17 芬兰上减了 20%**。斜着落地仍值得单独看。在早期试验里，更硬的 60,000 N·m/rad 后扭杆对直线落地有帮助，但车身大幅侧倾兼横滑时，RX1 左后整轮的摆幅反而变大。

我还让两版整车分别从 0.62 和 1.30 m 纯垂直落地，检查减振器到底压了多少。两车、两个高度、四个轮位共 16 个对照里，接地后头 300 毫秒的最大压缩量与旧车相差不超过 **1.98 mm**。在较高的那次落地，差值不超过 0.90 mm。

### 把车轮外倾调回原来的读数

新硬点改变了零垫片时的外倾，也改变了每调一格能获得的角度。以 RX1 后轮为例，原来每格 0.4 mm 对应约 0.25°，改完几何只剩 0.19°。WRC17 砂石和柏油需要的零点补偿甚至方向相反。最后在八套悬挂的 32 条左右外倾梁公式里，分别重标了零点和倍率，并保留 RX3 原有的左右偏置差。

22 份正式预设沿用原有垫片值，在平地以 15 km/h 直线滑行，**每个轮子的外倾与改造前相差都不到 0.02°**。RX1 的轴均值约为前 −1.61°、后 −1.51°。轮心从静态位置再压缩 60 mm，RX1 后轮获得的负外倾增量比原来少 0.025°，WRC17 芬兰少 0.071°，WRC17 柏油均衡少 0.136°。这是悬挂在压缩过程中的曲线变化。原有调校可以继续使用原来的外倾垫片档位。

[返回更新说明](./26.12.03.zh-CN.md#悬挂)
