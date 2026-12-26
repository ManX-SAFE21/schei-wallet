from types import SimpleNamespace

from electrum.fee_policy import FeeHistogram, FeePolicy, FeeTimeEstimates, FEE_ETA_TARGETS
from electrum.network import Network
from electrum.simple_config import SimpleConfig

from . import ElectrumTestCase


class Test_FeeHistogram(ElectrumTestCase):

    def setUp(self):
        super(Test_FeeHistogram, self).setUp()

    def tearDown(self):
        super(Test_FeeHistogram, self).tearDown()

    def test_depth_target_to_fee(self):
        mempool_fees = FeeHistogram()
        mempool_fees.set_data([[49, 100110], [10, 121301], [6, 153731], [5, 125872], [1, 36488810]])
        self.assertEqual( 2 * 1000, mempool_fees.depth_target_to_fee(1000000))
        self.assertEqual( 6 * 1000, mempool_fees.depth_target_to_fee( 500000))
        self.assertEqual( 7 * 1000, mempool_fees.depth_target_to_fee( 250000))
        self.assertEqual(11 * 1000, mempool_fees.depth_target_to_fee( 200000))
        self.assertEqual(50 * 1000, mempool_fees.depth_target_to_fee( 100000))
        mempool_fees.set_data([])
        self.assertEqual( 1 * 1000, mempool_fees.depth_target_to_fee(10 ** 5))
        self.assertEqual( 1 * 1000, mempool_fees.depth_target_to_fee(10 ** 6))
        self.assertEqual( 1 * 1000, mempool_fees.depth_target_to_fee(10 ** 7))
        mempool_fees.set_data([[1, 36488810]])
        self.assertEqual( 2 * 1000, mempool_fees.depth_target_to_fee(10 ** 5))
        self.assertEqual( 2 * 1000, mempool_fees.depth_target_to_fee(10 ** 6))
        self.assertEqual( 2 * 1000, mempool_fees.depth_target_to_fee(10 ** 7))
        self.assertEqual( 1 * 1000, mempool_fees.depth_target_to_fee(10 ** 8))
        mempool_fees.set_data([[5, 125872], [1, 36488810]])
        self.assertEqual( 6 * 1000, mempool_fees.depth_target_to_fee(10 ** 5))
        self.assertEqual( 2 * 1000, mempool_fees.depth_target_to_fee(10 ** 6))
        self.assertEqual( 2 * 1000, mempool_fees.depth_target_to_fee(10 ** 7))
        self.assertEqual( 1 * 1000, mempool_fees.depth_target_to_fee(10 ** 8))
        mempool_fees.set_data([])
        self.assertEqual(1 * 1000, mempool_fees.depth_target_to_fee(10 ** 5))
        mempool_fees.set_data(None)
        self.assertEqual(None, mempool_fees.depth_target_to_fee(10 ** 5))

    def test_fee_to_depth(self):
        mempool_fees = FeeHistogram()
        mempool_fees.set_data([[49, 100000], [10, 120000], [6, 150000], [5, 125000], [1, 36000000]])
        self.assertEqual(100000, mempool_fees.fee_to_depth(500))
        self.assertEqual(100000, mempool_fees.fee_to_depth(50))
        self.assertEqual(100000, mempool_fees.fee_to_depth(49))
        self.assertEqual(220000, mempool_fees.fee_to_depth(48))
        self.assertEqual(220000, mempool_fees.fee_to_depth(10))
        self.assertEqual(370000, mempool_fees.fee_to_depth(9))
        self.assertEqual(370000, mempool_fees.fee_to_depth(6.5))
        self.assertEqual(370000, mempool_fees.fee_to_depth(6))
        self.assertEqual(495000, mempool_fees.fee_to_depth(5.5))
        self.assertEqual(36495000, mempool_fees.fee_to_depth(0.5))


class Test_FeePolicy(ElectrumTestCase):

    def test_estimate_fee_honors_explicit_feerate(self):
        # an explicitly set feerate should be used at its full (sat/kvB) precision,
        # instead of being rounded to FEERATE_PRECISION decimal places
        self.assertEqual(45, FeePolicy('feerate:450').estimate_fee(100))    # 0.45 sat/vB
        self.assertEqual(64, FeePolicy('feerate:450').estimate_fee(141))    # ceil(63.45)
        self.assertEqual(125, FeePolicy('feerate:1250').estimate_fee(100))  # 1.25 sat/vB
        self.assertEqual(40, FeePolicy('feerate:400').estimate_fee(100))    # 0.4 sat/vB

    def test_estimate_fee_for_feerate_quantizes_by_default(self):
        # estimates not explicitly set by the user keep being quantized,
        # to stay consistent with what is displayed in the GUI
        self.assertEqual(40, FeePolicy.estimate_fee_for_feerate(fee_per_kb=450, size=100))
        self.assertEqual(120, FeePolicy.estimate_fee_for_feerate(fee_per_kb=1250, size=100))


class Test_ScheiQueue(ElectrumTestCase):
    """Schȅi: the ETA fees follow also the queue of now (owner 2026-12-23: too low vs mempool.space)."""

    # like the servers on 2026-12-23: core's estimate says about 1 sat/vB, the queue 3-4
    CORE = {1008: 1000, 144: 1000, 25: 1000, 10: 1050, 5: 1100, 2: 2200}
    QUEUE = [[8, 150_000], [4, 200_000], [3, 500_000], [2, 900_000], [1, 5_000_000], [0.2, 90_000_000]]

    def _est(self, queue, core=None):
        h = FeeHistogram()
        h.set_data(queue)
        e = FeeTimeEstimates(h)
        for n, fee in (self.CORE if core is None else core).items():
            e.set_data(n, fee)
        return e

    def _fees(self, e):
        return [e.eta_to_fee(pos) for pos in range(len(FEE_ETA_TARGETS))]

    def test_queue_raises_the_fee(self):
        #        1008  144   25    10    5     2     1
        self.assertEqual([1000, 1000, 1000, 1500, 3000, 4000, 4000], self._fees(self._est(self.QUEUE)))

    def test_estimate_is_the_minimum(self):
        core = {1008: 1000, 144: 2000, 25: 5000, 10: 8000, 5: 10000, 2: 20000}
        want = [1000, 2000, 5000, 8000, 10000, 20000, 30000]
        for queue in (self.QUEUE, [], None, [[1, 36_000_000]], [[5, 0]]):
            self.assertEqual(want, self._fees(self._est(queue, core)), queue)

    def test_no_estimate_stays_no_estimate(self):
        # then Schȅi asks the fee by hand: the queue alone never decides
        e = self._est(self.QUEUE, {144: 1000, 1008: 1000})
        self.assertEqual([1000, 1000, None, None, None, None, None], self._fees(e))

    def test_a_lying_server_is_capped(self):
        crazy = [[100_000, 50_000_000]]
        # 10 sat/vB, or 3 times the 2-block estimate when that is more
        self.assertEqual([1000, 1000] + [10_000] * 5, self._fees(self._est(crazy)))
        core = {1008: 1000, 144: 2000, 25: 5000, 10: 8000, 5: 10000, 2: 20000}
        self.assertEqual([1000, 2000] + [60_000] * 5, self._fees(self._est(crazy, core)))
        self.assertEqual([1000, 1000] + [10_000] * 5, self._fees(self._est([[float('inf'), 50_000_000]])))

    def test_faster_never_costs_less(self):
        import random
        rnd = random.Random(1)
        for _ in range(500):
            rates = sorted({round(rnd.uniform(0.1, 60), 2) for _ in range(rnd.randint(1, 40))}, reverse=True)
            queue = [[r, rnd.randint(0, 2_000_000)] for r in rates]
            core = dict(zip(FEE_ETA_TARGETS, sorted(rnd.randint(1000, 40_000) for _ in range(6))))
            fees = self._fees(self._est(queue, core))
            self.assertEqual(sorted(fees), fees, (queue, core))

    def test_the_policy_of_the_payments_uses_it(self):
        e = self._est(self.QUEUE)
        net = SimpleNamespace(fee_estimates=e, mempool_fees=e.mempool)
        self.assertEqual(300, FeePolicy('eta:5').estimate_fee(100, network=net))
        self.assertEqual(400, FeePolicy('eta:1').estimate_fee(100, network=net))
        # new data from the server count at once
        e.mempool.set_data([[6, 9_000_000]])
        self.assertEqual(600, FeePolicy('eta:5').estimate_fee(100, network=net))

    async def test_the_network_links_the_two(self):
        net = Network(SimpleConfig({'electrum_path': self.electrum_path}))
        self.assertIs(net.mempool_fees, net.fee_estimates.mempool)
