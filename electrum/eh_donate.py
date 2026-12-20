# Easy Heirs (schȅi), owner 19-20/12/2026: the free offer for Schȅi («Ti piace Schȅi?»).
# Pure logic, no Qt, no network, no wallet: which address (one per quarter, from a list written
# here and published on safe21.io/schei), the six round-sat proposals, and when to ask.
# Nothing here sends money: the payment goes through the normal send screens of the app.
import datetime
from typing import List, Optional, Tuple

from . import constants

# One plain bc1q address per quarter, from the owner's donation-only wallet (index 0 = 2027-Q1).
# NOT an xpub: an xpub in open code would expose every key of the wallet.
ADDRESSES_MAINNET = (
    'bc1qn63u5qcch2l6rp5jgtegx5zdrwc9hxku8jak78',
    'bc1qcagslfvarv2gn92anws4s94qtwywy7m0ajux65',
    'bc1qa32le64kw6l3w64pwl9w9theeavzk2htdl3qdn',
    'bc1qg9vvqahfxzstwet9d6t9yzv5z4jlsk827fwre2',
    'bc1q9h4cj2xdaasj6lt4zp2laqllk49lajd8w526tx',
    'bc1qtnmtd4a2mam3trx8tq2njm35tuaf0ajvwjp3xy',
    'bc1qhxq3rd7k22vphyvn6esyp6p7j69lmjjc9yxv9x',
    'bc1qcgjj7ksqudsp9uq4xsk73lw0jf5zd38tshy37k',
    'bc1q2d4shzvjfg4ul4zly87hyqc7ntdfhg5rgzqcpx',
    'bc1qrz0ufu7rjnuc4dqqusd6vexr4pxyzfndhxa82r',
    'bc1qd6t756lh7qzpu9dd3ulqv3y3aasvvjj9k00203',
    'bc1qpca869prfgpstqd4l97aqcg3x3tc3gfz7daz8m',
    'bc1qtn59u8mqnzpfnxys7utf4ll2xk8fpp3q40hcz0',
    'bc1qrqq75j58ps0femgg4uxf8s00sc4wklphsxa5j9',
    'bc1qcfr50zdghqdd838ncngz76aykvr6mkurfevd99',
    'bc1q9aqkvt6z3s3hkn729l03rrn56ld5p3x9kpjf4c',
    'bc1q748c75fqfjzf6f5emt8e29w82rdtla448uug8y',
    'bc1qnaxtgn5c0zgf6xu4r4vffsaugr9e2e3afn3ku3',
    'bc1q398hcksfwnsjaxf0ze595gt8fhf9kzzdgnr0ln',
    'bc1qcpgnnv6ty5emnkggk4jqkxqvqk3m83gw5s8eyu',
    'bc1q6kgd9uusc60lklmsk849fex486jxcy920y33dt',
    'bc1qergxgn7ehqycz83w4wfl683uvnqul5pxcczpdc',
    'bc1qvxn7eam2m5ezwpfx7zpq38s2j56syez6m70fzs',
    'bc1qf2amr3rg5yern9tlcv4tyy9hpr89l4vlcspan7',
    'bc1qzx6aad25cny2hn3avupqt4p2estchn73udh60e',
    'bc1qw3f75lfwan0ml4qz5n2l0xgkgtqf8g024mr88v',
    'bc1q7zz8w0mcnp6lvmgnvmh60upxg0pu4sxagmckqq',
    'bc1q6flegcuedu84au5fn65hfnvys6342vuzmzur63',
    'bc1qy7wg7rhk77gz4nyr26c336f7ugsr8qau7vnzyu',
    'bc1qqfjkej6s7qrvsw4vkztsdz95223z0udqhdnrjy',
    'bc1qd6sjg480msxvtrxhlhtxd7wvm3a3j0e0vx2chy',
    'bc1qmy2edkj66gkknjnng45s29nr5ztel27gqcy6cj',
    'bc1qzjcnmucjvl5r53p380y9rux8agdqepmz0p320a',
    'bc1qu5zw3zs28vx228y53kwju0x93jdha95jxve83u',
    'bc1qk7ytepjgev3rvsqq36rcy2307j8h25maxz2c7e',
    'bc1qwkyqvfh4ln4rn5lt8rej6xh3k06cwlpne4qxfa',
    'bc1qyxtlr9z7dk90xcqlvn93rnsj37pjhmpnp6l8ne',
    'bc1qfwgnhudvghwwp3pzk79l78jde3yjkjfyjn9ktg',
    'bc1q34qmuued3fzvs7gaj8rmuu7ffgnthr5sjddxdn',
    'bc1qu82f30m423486arl83n5qzn2dz6rgjlltusg04',
    'bc1qrp3ssnfykgd69a68fcez4vhcpluz2f9pf4l6ss',
    'bc1qzlhppjl6e4v8qectpcsfq6z5p8fd88wmx9rq32',
    'bc1qmczedt3vyygcc4turex300rks8a3q6mhldt5kc',
    'bc1qhgz6hkxum99dq72uuwvuujpskh20z4p9el5gvr',
    'bc1qxjn4gk6eu62e0dhv4eafa37rnaywg2a2qynk07',
    'bc1qszndh68anw7hy7quyl8awy59gpd6av7hve235n',
    'bc1qd7jflr4ggvr7avdcse8w4zgyksl4g8qrarm6k6',
    'bc1q74h4hkaauc0f4c3vmt2nmtnk48ystau8c2pp4f',
    'bc1qqjs8eyqznv0p7z9htwvs0hlkkrxkdcnm687hmc',
    'bc1q5d97nsqfdlzthntzz5jry7l3u8sf06xwlrpdac',
    'bc1q9pkhnxg83d0udfqxw52mczjhtw5hqf30v0qe4g',
    'bc1q3uflw7r0f25wfmg462hrkzumj5x695xtjwq7sd',
    'bc1qlkusfhjkk7w8v33rrmg85frzff3r323g70fwty',
    'bc1q49dvs9hswylgsuqwn0lek63ej6ljk4dugsh94m',
    'bc1qj2g4zw4qhglujqj5900lvl9xxtkf4wdfqwqlc3',
    'bc1q29qugflgu2cf5qt8004yhrvyfu5dtymjg7jech',
    'bc1qc62fdwcf9xcyll4h2qlu6w0wmdavgntdrm78yl',
    'bc1ql7j8l2kga28jh5g0r898w847sdmcvus5rx6azk',
    'bc1q249dsq7448d5eqw76rwztskj4t7tmqcpwa5869',
    'bc1qm6r2gwv72gygm8dvyydu5drxkpqrtdye2n25lu',
    'bc1qxvdkv4g9e4vw9sk0uq8f8duq5h8529x62ef0ap',
    'bc1qax84usgngnfu2us2wgxhqg0u6ljws280hv4jmf',
    'bc1q4h6ad7qw8qs3ma5krac20qct2cxqqrq3wa553w',
    'bc1qesnnknrh4jsrpxm99z7af6eg4xpmlmtj95009x',
    'bc1qy4ea95dmq4d8y6psd89j4rs6u4lxyjuvkru9e5',
    'bc1q049wn2me55lqxhr5c78096q3hyeyngt2y5wle9',
    'bc1q4p6m24wkdg8ejs276xstqm5x572uvpsuhjeqpm',
    'bc1qd62gj7rpewh5j47x35lyku0pz0defr92jy8sss',
    'bc1qvxhqzatprqj3pxelnyrkmtfdj8kjgtwsettkjn',
    'bc1qq72ymxjl3zkt6dprfvz4vsxmu8x77j9ggftz0y',
    'bc1qqh5d9t3w0ptujtkrtwp598euvzgp3hvs5ehn5y',
    'bc1qg5k99azszlsc6qn55kl9y9jm62mqwv87vltqv0',
    'bc1qhfhy5mxan4m7kkhw0tnp53dfpdhrk9vfc9halt',
    'bc1qjsk527n5ufvc6jzfqc28ppym82uc4duwnj9qah',
    'bc1q7evsrge5udtt58fkq3gw9g5k65c3r5lny86ndx',
    'bc1qpjkf679efk2rghsz6x23a3rt0yxfwudgk0kp8g',
    'bc1qqgzhajlgsuwqzp3d8k3ze326fy7ewpsfnum20j',
    'bc1qxueky777ym47h9wgx9rtvg99wralj4xkmdrljp',
    'bc1q3d43ydc5ymg4qxq4fg9r3d9axs63sh9j9jgj3v',
    'bc1qhjut5yae403vyfseyg6852xkt48hh4jk8w72wm',
    'bc1qesd8er3eq74mswl397xnd5fsd5hdrhgzewk336',
    'bc1qnvdug0ghktj6kcqpsmk0zpydvfxxvv8xc040ex',
    'bc1q9rem0u3x692dc7nwcdteh5h5n6c7sahmclq6up',
    'bc1qgcse04hdctna8hfnpjntsnutzhyv68dxnj6rjn',
    'bc1qhpkxcm6g9665tjeyp6rajskfcdtzcvy0jz88yy',
    'bc1q9vj3jzvgnlwzcp6cuntdul09m7m7x7kd9cqep0',
    'bc1q2axkwxy7gajt6skx3npkqzm7ve0gh355453lwv',
    'bc1qd966g3tntz5ngzx9kvvxrv2lygjjjd00h4npyc',
    'bc1quzlmedwk9tkmukjkat5hf7mslwc29ekvmppqpl',
    'bc1q9qww7mv06ltp682v07zxlk70ayvdtccu9z6uh5',
    'bc1q8mwdl7em5lpdzr2rm2td54qxgf9d4grfdurz4z',
    'bc1qkhp87ech4fl4lm6yc9ykt67w93j4w0wgnpsxc6',
    'bc1qs6yfsx02w84w2hck5vzfr2387lgqttqxa3hh27',
    'bc1q8x7atke53w9gldlr64495050jt66zgm6jrlem7',
    'bc1q3zy7q4prvlr5f80rqsxc6ynmcfkjhxre3jnrwn',
    'bc1qrq5tqeyx6mxalqltvdx9g0qmlvjvhzvhxgtqaa',
    'bc1qexs6x3mzc6q0aa7kpdu4f2anyq9zyavcm6qlse',
    'bc1qwkf3y6ygwm75scszn5ntv6wzfhuuvg4ykukaz6',
    'bc1qm9xnl4n3az2p8snsdzys0v0wcm3c3dv5gqdv4l',
    'bc1qangp3e47cr7fqfrjlsfqpcudll5etrhqnpheta',
)
# Test addresses (100 too), only for the testnet4 app.
ADDRESSES_TESTNET4 = (
    'tb1q4trps583whfwh7y7hwyr6p7z3kx6elmy467877',
    'tb1qcdyrvjraf4xq25wc40vgm6t3tvgy8g6vf73ugt',
    'tb1qf3h8xreujfujelu0u7x72k6ry4e552a59hjnuv',
    'tb1qd2qsssyaamxavg77qtm5e4aqt4kw5la39yqd6x',
    'tb1q24tf0ldw70z4kw07y5tzy3faehjnzszjnvmkng',
    'tb1qxa7es3qw32uhsummkxl43lean0rr4nsmn38v3g',
    'tb1q7ckl0jkdn7pjvsmrnrn9j8jcp8vszxkq4xsh5n',
    'tb1qkevmp0j0248jakuaepnjyrzygvale9c0ws3wku',
    'tb1qmj57astyamsamp5mp0ydlcpzcp9acw6yjdkt4n',
    'tb1q26al5nvzvlp6dqp4vudrv432rzwmpn353amxmd',
    'tb1qggh0md6mt6seqa593jd53zesnlg9qxwsjzfvwj',
    'tb1q5hrdf59gng6fn0fk7htujr76prh4y8pcupgw69',
    'tb1qvrncjja9qu8qg070x3lknx38t6mrlnxaz68jes',
    'tb1qky5h7xmdg6dvpvjmmc4rd3msm8hsnvzmkcw75z',
    'tb1qmv9m2sfpqhe06uvke5xlwcph344vjvm94nrekt',
    'tb1qpetpcuvd0gwa6kjvfyppgvy2qt7w3wl8n0ckky',
    'tb1q7xvf03w0whces2vtp3k9ygtlesn7g260xpp07m',
    'tb1q82xjgdw5r6vjd8y0pc3hfl27nqalx8yunhvqae',
    'tb1qp2433jtn4fp2t4d5thlxnl5kwyedqd7amkgxcx',
    'tb1q7e4ghvw2tz6m8a8ggkszljkycwcssyjle3alph',
    'tb1quk6cprw0h36em669p9wwvf4c38wnwx8hp3g62h',
    'tb1qs25ptr6jl0rqvu3h0ssvcuwujw3unfwkjysvy0',
    'tb1qsmvctsel3ctfx0z5h6g67640jnq89je4ztzp8z',
    'tb1qsw28xq856slpscmqw82c85n2l24a6medvhk5js',
    'tb1qqcq40z4ctav7ukucuw28kqlzvhspmtp4l9t36m',
    'tb1q5n8f9nhk4vk8eateju9f86qyk9nd4w9yc39jlz',
    'tb1qekvv4mwk4ur8f32cgckwwsue6vevwevfr99lzc',
    'tb1qvfar70p5j3f46ddd0jaclk9mh9wdja5mlc5plf',
    'tb1q87sf6jsfe90guzpeaes3t9srwcgd2r0v9fufhc',
    'tb1q7xh4t533hstdsj27ndwefnlg2q4du08qemlg2l',
    'tb1qgdd6wxh7scw6wgmzal9s9krsyvzcd5wxxclehc',
    'tb1qmn8pns73ufd4vfus8r0y5983xn3ngzg05re9j9',
    'tb1qcp5uexzpn0ufl8udt9tedyhal5wryd4p9z92f3',
    'tb1qyxun63rgp2gx26ff8w7ntmk584qvw4htyvff2s',
    'tb1qrsxh7g335emccg0l2gp45ptq9ex92eafac4xeq',
    'tb1qll37e430ms5tm7nu376rhha3rteyvt2zm3pvs5',
    'tb1qc93m00mjlu6998knul8eng77l2q73m4pmnd6lr',
    'tb1qk77w40vd3ppn9hvz9cv9kyyg9tevdz773qg704',
    'tb1qld2asdmja3lwlkz3kc53aeuxu80f7cfu9vhv0k',
    'tb1qwy6txfheanu29srsa70mq6gfq3584ytj40ppt9',
    'tb1qn6w6236r8sr056937v026u8n2anldq0paqxfy3',
    'tb1q0697smhtxudllk95xxl0x79nzv6fxen394z5sm',
    'tb1qzekt6msqcpa765a6ze25phgdxq00ljdv2eeshp',
    'tb1qpwdjgp8yf4acdqfrdc9k8hzpuu0t6z34mnu4t7',
    'tb1q5ac9rrgk0l3sxc0uyteat9ju2rj023fx9k8slj',
    'tb1qdv6h06najec8tcvg5emxzwrr9tnk604szwlkyg',
    'tb1qzh8se2l3fnfndkyju3k82srr9s6e6gygsvwvf3',
    'tb1q4xg02aafrzcmlea996y7yn0gr4kw0p7h58udle',
    'tb1qx8jtawzsq75gumx0h4dhawflu6fj0ae78x5y3x',
    'tb1qs0u9k8kkl5f8xvcg8lp28n80zkp456krktqcdf',
    'tb1qdesnljmyy2mxhd2nlpvfwdxflsd3u4heprpuhf',
    'tb1q659lal0x7sdpsen3d0hcj9t8p29369k008443w',
    'tb1q4rz44wkmmcrjtlrxarg6f33289azkfcyhrp69t',
    'tb1qm85ft62w34wfsre58l9ccs288j8zy82p9sdjle',
    'tb1qzve4m35068kfwmxkydq6fpuesgygmrlq7kl44n',
    'tb1qgex9h9zx4ndttgsrzzfp3r0g5rgfkks737d369',
    'tb1q5457ff6rgdggfa06u2x87f9cjqc3vv0yy5fsgv',
    'tb1qm9q4gh78pt3gk5mf0f53snpuls75du2t4mngqx',
    'tb1qpnttmj0n8y8a0gm0869hndmt2hupllleqkezjg',
    'tb1qva9g8dxqjxf7tlu42tj8ler6hdpd70qvd55u0x',
    'tb1qnnkxkjedx8xmeapa39nnll6deu3zew6s8sgzl5',
    'tb1qu8f3ecaw6a7nmuhgs9v0g8r5m7mx7hmazzyfjv',
    'tb1qelw9ul0k2z8xuptjfwrnuuxlj62mlgml20xrw6',
    'tb1q6y3ssecg7wlngr8x2cuqnkyzwtl3qg38tr96nu',
    'tb1qjl2p9u3ekrpkev6t7q774hn3yn6mvewjhhfvnx',
    'tb1q4mk5y3zsauamycyy8egtreeen7rjtz8q2qf886',
    'tb1q6gpgq7czp52lae2sw79mccescwpshttfeqtjg4',
    'tb1qntavn52tpul8yr9w50a50m9zta3e0ynhh2zwqc',
    'tb1qwrum738yzkk5vwmlg4a2t7dfg4aucs6c66s52c',
    'tb1ql7y88uvakeqz6cyrpctulnvp05d6h9ejffl7sy',
    'tb1qjg4haeun0p43vlq3l79xujqqq0e9mz805vmlwp',
    'tb1q87l3j9jrqq3svdfauxuxr2e9wh7xnygfawxjl7',
    'tb1qemfh5u3kf80njj3ez0292jtxh8za5tf302l8gq',
    'tb1q28cxtrmq9s5p2mx26hqgnvt963x24n5cw4rar5',
    'tb1qy2hg0xsrj74w5w2cfzvhaajfcw3qjzs9kl2xmk',
    'tb1qcvnxrtsjhw5qfzn9m5huulurequn22agr6xfpq',
    'tb1qp97cse3me692lahg79c4qkzgr3nyqzm3fv2jwc',
    'tb1qgq4jg3srrnnxfhuj4rflz6s07hdjwedmmdqnsd',
    'tb1qh6vm7758n4ftnfwlly4ucjwm0sqwm62qp37lny',
    'tb1qn68elhy4s3ah6trd0ayyrz39ddtmj8h52drq3e',
    'tb1q4njlj6q0mdqqcuuv7vs924nu2glv04xmsvsll2',
    'tb1q5wjj26eux64vnjm3yal0qeu8hez39z053pwgee',
    'tb1q4y2d72gdcv2d7r4e4lgcaqtfym2qzjmkvgrss4',
    'tb1qmdh72rjllnt66dqcce9cp29cytgcm67etkf9zw',
    'tb1qtc54eu4llt5r5lmvsan3tr248qxc0s39t9zud4',
    'tb1qeq5zpe7llcdtvc4e64fhcrndnsfllxuny5k8ym',
    'tb1qt8l07cer8snr9fzwwzvhef4rwxm7uf9lpsmjkl',
    'tb1qsvnvuyn5ae7mwwymnwnvzex6a37ejzjqc6u7qa',
    'tb1qn76e5hqatec7mg760uex5uy3jtvf88xruv9a3e',
    'tb1q0603q5tr3495zq0j9hmxy6kajvzeye2tr9sz7c',
    'tb1qz0t90hdsjwk89yj9d9edvh3pculf2aktjvw5xu',
    'tb1qgtceffuwq0klu6w3fs5csksx0la77jy3udjpcx',
    'tb1qlcndmlzrwyr7dlaj9y37nsz3vsxj4r0cwyunz9',
    'tb1qcyxvg7y3hqeys69hgfhexxdzzlgj86tlu9feuy',
    'tb1qr57fqkle8zh39ex2x795lq3cp0d286ls75kxnk',
    'tb1q7vae9nsq5pl80ajt56xmzp6t4w038j26w85nm7',
    'tb1qv5k4zs29zza88l7snuyzkrmun05rcjvt7t2km5',
    'tb1q0y58zmjtvpd3xtg56a5y9aze98h4wglwrzexj3',
    'tb1qykfal207fsah3tu5xrux2nyt54msuurc6ajrcg',
    'tb1q2nracxqldgz9vr5s38wpv74mwl36ym8lfstw9q',
)

FIRST_YEAR = 2027           # quarter 0 = 2027-Q1 (also for any earlier date)
TARGETS = (5, 10, 20, 30, 50, 100)   # in the currency of the person (euro by default)
SUPER_TARGET = 100          # this one is «Superdonatore»
MIN_SATS = 500
FIRST_WAIT = 30 * 24 * 3600     # never in the first 30 days
ASK_EVERY = 90 * 24 * 3600      # at most once every ~3 months
PAYEE = 'Sostieni Schȅi (SAFE21)'   # the name shown on the review screen (not translated: a name)


def addresses() -> Tuple[str, ...]:
    """The list of this network; none for a network that is not mainnet or testnet4."""
    name = getattr(constants.net, 'NET_NAME', '')
    if name == 'mainnet':
        return ADDRESSES_MAINNET
    if name == 'testnet4':
        return ADDRESSES_TESTNET4
    return ()


def quarter_index(today: datetime.date) -> int:
    """Quarters since 2027-Q1 (2027-01-01 -> 0, 2027-04-01 -> 1); any date before 2027 -> 0."""
    q = (today.year - FIRST_YEAR) * 4 + (today.month - 1) // 3
    return max(0, q)


def address_for(today: Optional[datetime.date] = None) -> Optional[str]:
    """The address of this quarter, or None when the list of this version has ended."""
    today = today or datetime.date.today()
    lst = addresses()
    i = quarter_index(today)
    return lst[i] if i < len(lst) else None


def is_donation_address(address: str) -> bool:
    return bool(address) and address in addresses()


def round_sats(x) -> int:
    """Round to cifre tonde: under 10.000 -> 500, up to 50.000 -> 1.000, above -> 5.000. Never under 500."""
    x = float(x)
    step = 500 if x < 10000 else (1000 if x <= 50000 else 5000)
    return max(MIN_SATS, int(x / step + 0.5) * step)    # half goes up (not Python's round-to-even)


def proposals(sats_per_unit, mult: int = 1) -> Optional[List[Tuple[int, int]]]:
    """The six buttons: [(sats, amount in the currency)] for 5, 10, 20, 30, 50, 100.
    `sats_per_unit` = satoshi for one unit of the currency; `mult` = the currency's scale
    (1 for euro; a currency with small units, e.g. yen, uses bigger numbers). None / 0 / bad
    rate -> None: the person types the satoshi by hand."""
    try:
        r = float(sats_per_unit)
    except (TypeError, ValueError):
        return None
    if not r > 0 or r != r or r == float('inf'):
        return None
    return [(round_sats(t * mult * r), t * mult) for t in TARGETS]


def is_super(target_amount, mult: int = 1) -> bool:
    return target_amount == SUPER_TARGET * mult


def should_ask(now, first_seen, last_asked, never, online, address) -> bool:
    """May the sheet appear now? All times are UNIX seconds."""
    if never or not online or not address:
        return False
    if not first_seen or now - first_seen < FIRST_WAIT:
        return False
    if last_asked and now - last_asked < ASK_EVERY:
        return False
    return True


def bip21(address: str, sats: int) -> str:
    """The payment link the normal send screens understand (amount in BTC, no label: the name
    on the review screen comes from PAYEE and only for an address of the list)."""
    return 'bitcoin:%s?amount=%s' % (address, '{:.8f}'.format(int(sats) / 100000000).rstrip('0').rstrip('.'))
