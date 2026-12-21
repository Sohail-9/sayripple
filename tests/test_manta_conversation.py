# SPDX-License-Identifier: MIT
import asyncio
from unittest.mock import AsyncMock, Mock

import pytest

from sayripple.audio.utterance import is_stop
from sayripple.live.agent import LiveAgent
from sayripple.live.base import LiveEvent
from sayripple.live.fake import FakeLiveBackend


@pytest.mark.parametrize("text", ["Manta stop", "रुको", "Manta, ruk jao", "बस करो", "band karo"])
def test_manta_stop(text):
    assert is_stop(text)


def test_partial_correction_and_frame_pacing():
    async def run():
        s = Mock(emit=AsyncMock(), stop=AsyncMock())
        agent = LiveAgent(s, FakeLiveBackend(), None, None)
        s.clock.now.return_value = 10.0
        idle = agent.frame_gap()
        await agent._on_event(LiveEvent("transcript_in", text="ruko", final=False))
        assert agent.frame_gap() < idle
        await agent._on_event(LiveEvent("transcript_in", text="ruko aur mujhe dikhao", final=True))
        s.stop.assert_not_awaited()
        s.clock.now.return_value = 15.0
        assert agent.frame_gap() == idle
        await agent._on_event(LiveEvent("transcript_in", text="Manta, ruko", final=True))
        s.stop.assert_awaited_once()
        assert agent.heard_stop
        await agent._on_event(LiveEvent("activity", active=True))
        assert not agent.heard_stop

    asyncio.run(run())


def test_provider_interrupt_cancels_inflight_tool():
    async def run():
        agent = LiveAgent(Mock(emit=AsyncMock()), FakeLiveBackend(), None, None)
        pending = asyncio.create_task(asyncio.sleep(60))
        agent._tool_tasks["pending"] = pending
        await agent._on_event(LiveEvent("interrupted"))
        await asyncio.gather(pending, return_exceptions=True)
        assert pending.cancelled()
        assert "pending" in agent._barged

    asyncio.run(run())
