//~~~~~~~~~~~~~~~~~~~~~The Terror of Necromancy Generic~~~~~~~~~~~~~~~~~~~//

generic script HeroGotYeeted {
   void run() {
      this->DataSize = YEET_SIZE;
      this->Data[YEET_DURATION] = 0;

      while (true) {
         if (this->Data[YEET_DURATION]) {
            --this->Data[YEET_DURATION];

            if (this->Data[YEET_NOACTION])
               disableLink();

            if (CanWalk8(Hero->X, Hero->Y, AngleDir8(WrapDegrees(this->Data[YEET_ANGLE])), 1, false)) {
               int vx = VectorX(this->Data[YEET_STEP], this->Data[YEET_ANGLE]);
               int vy = VectorY(this->Data[YEET_STEP], this->Data[YEET_ANGLE]);
               LinkMovement_Push2(vx, vy);
            }
            else {
               this->Data[YEET_DURATION] = 0;
            }
         }

         if (this->Data[YEET_NEW_YEET]) {
            // TODO add effect here
         }

         this->Data[YEET_NEW_YEET] = false;

         Waitframe();
      }
   }
}

enum HERO_YEET_DATA {
   YEET_ANGLE,
   YEET_STEP,
   YEET_DURATION,
   YEET_NOACTION,
   YEET_NEW_YEET,
   YEET_STOP_AT_SOLID,
   YEET_SIZE // Setting the size of the data array by position (5th slot)
};

void yeetHero(int angle, int step, int duration, bool noAction, bool stopAtSolid) {
   genericdata gd = Game->LoadGenericData(Game->GetGenericScript("HeroGotYeeted"));
   gd->Data[YEET_ANGLE] = angle;
   gd->Data[YEET_STEP] = step;
   gd->Data[YEET_DURATION] = duration;
   gd->Data[YEET_NOACTION] = noAction;
   gd->Data[YEET_NEW_YEET] = true;
   gd->Data[YEET_STOP_AT_SOLID] = stopAtSolid;
}

// clang-format off
@Author("Moosh")
generic script MinecartGeneric {
   // clang-format on

   using namespace MinecartNamespace;

   void run() {
      if (!GBMinecarts[MCI_FIRSTLOAD]) {
         GBMinecarts[MCI_FIRSTLOAD] = true;
         GBMinecarts[MCI_NOAIRSCROLL_QR] = Game->FFRules[qr_NO_SCROLL_WHILE_IN_AIR];
      }

      int cartScript = Game->GetFFCScript("GBMinecart");
      int trackScript = Game->GetComboScript("GBMinecart_Track");

      GBMinecarts[MCI_INMINECART] = false;

      WaitTo(SCR_TIMING_POST_FFCS);

      Game->FFRules[qr_SCROLLWARP_NO_RESET_FRAME] = true;
      Game->FFRules[qr_NO_SCROLL_WHILE_IN_AIR] = GBMinecarts[MCI_NOAIRSCROLL_QR];

      this->ReloadState[GENSCR_ST_RELOAD] = true;
      this->ReloadState[GENSCR_ST_CONTINUE] = true;

      int lastScreen = -1;
      int lastDMap = -1;

      bool waitRepositionCarts;
      while (true) {
         WaitTo(SCR_TIMING_POST_FFCS);

         if (lastDMap != Game->CurDMap || lastScreen != Game->CurScreen) {
            lastScreen = Game->CurScreen;
            lastDMap = Game->CurDMap;

            // ListMinecartPositions();

            // Tell the script to wait on scrolling to update carts for the new screen
            if (GBMinecarts[MCI_INMINECART]) {
               waitRepositionCarts = true;
            }
            SpawnCarts(cartScript);
         }

         int id = GBMinecarts[MCI_CURRENTID];

         if (waitRepositionCarts && Game->Scrolling[SCROLL_DIR] == -1) {
            if (GBMinecarts[MCI_INMINECART]) {
               GBMinecarts[MCI_CARTX] = VBound(Hero->X, Region->Width - 16, 0);
               GBMinecarts[MCI_CARTY] = VBound(Hero->Y, Region->Height - 16, 0);
            }
            waitRepositionCarts = false;
         }

         if (GBMinecarts[MCI_INMINECART]) {
            Game->FFRules[qr_NO_SCROLL_WHILE_IN_AIR] = false;
            ++GBMinecarts[MCI_SFXTIMER];

            if (GBMinecarts[MCI_SFXTIMER] >= MINECART_SFX_FREQ) {
               GBMinecarts[MCI_SFXTIMER] = 0;
               Audio->PlaySound(SFX_MINECART);
            }

            PreventScrolling();

            WaitTo(SCR_TIMING_POST_EWPN_SCRIPT); // Before Link moves

            if (Game->Scrolling[SCROLL_DIR] > -1) {
               WaitTo(SCR_TIMING_POST_PLAYER_ANIMATE); // After Link moves

               SetSpecialLinkSprite();
               int cmb = GBMinecarts[MCI_CARTCOMBO];
               int cs = GBMinecarts[MCI_CARTCSET];
               int dir = GBMinecarts[MCI_CARTDIR];
               Screen->FastCombo(SPLAYER_NPC_DRAW, Hero->X, Hero->Y, cmb + dir + 4, cs, OP_OPAQUE);
               Screen->FastCombo(SPLAYER_PLAYER_DRAW, Hero->X, Hero->Y, cmb + dir + 8, cs, OP_OPAQUE);
            }
            else {
               if (!CanUseItemInMinecart(Hero->ItemA)) {
                  Hero->InputA = false;
                  Hero->PressA = false;
               }
               if (!CanUseItemInMinecart(Hero->ItemB)) {
                  Hero->InputB = false;
                  Hero->PressB = false;
               }
               if (!CanUseItemInMinecart(Hero->ItemX)) {
                  Hero->InputEx1 = false;
                  Hero->PressEx1 = false;
               }
               if (!CanUseItemInMinecart(Hero->ItemY)) {
                  Hero->InputEx2 = false;
                  Hero->PressEx2 = false;
               }

               // Move until hitting a platform to get off
               if (MoveCart(cartScript, trackScript)) {
                  SetMinecartVar(id, MCII_MAP, Game->CurMap);
                  SetMinecartVar(id, MCII_SCREEN, Game->CurScreen);
                  SetMinecartVar(id, MCII_X, GBMinecarts[MCI_CARTX]);
                  SetMinecartVar(id, MCII_Y, GBMinecarts[MCI_CARTY]);
                  SetMinecartVar(id, MCII_DIR, OppositeDir(GBMinecarts[MCI_CARTDIR]));
                  SpawnCart(cartScript, GBMinecarts[MCI_CURRENTID], GBMinecarts[MCI_CARTX], GBMinecarts[MCI_CARTY], 1);
                  GBMinecarts[MCI_INMINECART] = false;
                  continue;
               }

               Hero->X = GBMinecarts[MCI_CARTX];
               Hero->Y = GBMinecarts[MCI_CARTY];
               Hero->FakeZ = MINECART_LINKYOFFSET;
               Hero->FakeJump = 0;

               WaitTo(SCR_TIMING_POST_PLAYER_ANIMATE); // After Link moves

               Hero->X = GBMinecarts[MCI_CARTX];
               Hero->Y = GBMinecarts[MCI_CARTY];
               Hero->FakeZ = MINECART_LINKYOFFSET;
               Hero->FakeJump = 0;

               SetSpecialLinkSprite();
               int cmb = GBMinecarts[MCI_CARTCOMBO];
               int cs = GBMinecarts[MCI_CARTCSET];
               int dir = GBMinecarts[MCI_CARTDIR];
               Screen->FastCombo(SPLAYER_NPC_DRAW, Hero->X, Hero->Y, cmb + dir + 4, cs, OP_OPAQUE);
               Screen->FastCombo(SPLAYER_PLAYER_DRAW, Hero->X, Hero->Y, cmb + dir + 8, cs, OP_OPAQUE);
            }
         }

         Waitframe();
      }
   }
   // List off all minecart locations in the console
   void ListMinecartPositions() {
      printf("\nMINECARTS AS OF SCREEN %d\n\n", Game->CurScreen);
      for (int i = 0; i < GBMinecarts[MCI_ACTIVEMINECARTS]; ++i) {
         printf("MINECART %d\n", i);
         int map = GetMinecartVar(i, MCII_MAP);
         int omap = GetMinecartVar(i, MCII_ORIGINALMAP);
         int scrn = GetMinecartVar(i, MCII_SCREEN);
         int oscrn = GetMinecartVar(i, MCII_ORIGINALSCREEN);
         int x = GetMinecartVar(i, MCII_X);
         int ox = GetMinecartVar(i, MCII_ORIGINALX);
         int y = GetMinecartVar(i, MCII_Y);
         int oy = GetMinecartVar(i, MCII_ORIGINALY);
         int dir = GetMinecartVar(i, MCII_DIR);
         printf("  Map %d (%d)\n  Screen %d (%d)\n  X %d (%d)\n  Y %d (%d)\n  Dir %d\n", map, omap, scrn, oscrn, x, ox, y, oy, dir);
      }
   }
   // Move the cart by one step, handling turning. Returns true if dismounting
   bool MoveCart(int cartScript, int trackScript) {
      Hero->ShadowXOffset = 1000;
      Hero->NoCollisionTimer = 1;
      // TempLinkState_UnsetCollDetection(1);
      GBMinecarts[MCI_CARTTEMPSTEP] += GBMinecarts[MCI_CARTSPEED];

      while (GBMinecarts[MCI_CARTTEMPSTEP] >= 1) {
         // When grid aligned, process turns
         if (GBMinecarts[MCI_CARTX] % 16 == 0 && GBMinecarts[MCI_CARTY] % 16 == 0) {
            int dir = GBMinecarts[MCI_CARTDIR];
            int track[4];
            GetTrackData(trackScript, track, GBMinecarts[MCI_CARTX], GBMinecarts[MCI_CARTY]);
            int track_id = track[0];
            int track_canTurn = track[1];
            int track_biasDir = track[2];
            int track_flags = track[3];

            int newdir;
            // Check the track under the cart
            {
               // If you can go straight
               if (track_flags & (1 << dir)) {
                  newdir = dir;
               }
               // Else try the bias direction
               else if (track_biasDir != OppositeDir(dir) && track_biasDir > -1 && track_biasDir < 4 && track_flags & (1 << track_biasDir)) {
                  newdir = track_biasDir;
               }
               // Just try everything man
               else {
                  for (int i = 0; i < 4; ++i) {
                     if (i != OppositeDir(dir) && track_flags & (1 << i)) {
                        newdir = i;
                        break;
                     }
                  }
               }

               // If turning is allowed, let that influence things
               if (track_canTurn) {
                  if (Hero->InputUp && track_flags & (1 << DIR_UP) && OppositeDir(dir) != DIR_UP)
                     newdir = DIR_UP;
                  else if (Hero->InputDown && track_flags & (1 << DIR_DOWN) && OppositeDir(dir) != DIR_DOWN)
                     newdir = DIR_DOWN;
                  else if (Hero->InputLeft && track_flags & (1 << DIR_LEFT) && OppositeDir(dir) != DIR_LEFT)
                     newdir = DIR_LEFT;
                  else if (Hero->InputRight && track_flags & (1 << DIR_RIGHT) && OppositeDir(dir) != DIR_RIGHT)
                     newdir = DIR_RIGHT;
               }
            }

            // Next check the track in front of the cart
            int tx = GBMinecarts[MCI_CARTX] + DirX(newdir) * 16;
            int ty = GBMinecarts[MCI_CARTY] + DirY(newdir) * 16;
            GetTrackData(trackScript, track, tx, ty);
            track_id = track[0];
            track_canTurn = track[1];
            track_biasDir = track[2];
            track_flags = track[3];

            // If another cart is in the way, turn around
            if (BlockedByCart(cartScript, tx, ty)) {
               GBMinecarts[MCI_CARTDIR] = OppositeDir(dir);
            }
            // If it's a landing pad, return true
            else if (track_id == MTT_LANDINGPAD) {
               GBMinecarts[MCI_CARTDIR] = newdir;
               GBMinecarts[MCI_CARTTEMPSTEP] = 0;
               Hero->ShadowXOffset = 0;
               Game->FFRules[qr_NO_SCROLL_WHILE_IN_AIR] = GBMinecarts[MCI_NOAIRSCROLL_QR];
               return true;
            }
            // If it's not a track at all, turn around
            else if (track_id == -1) {
               GBMinecarts[MCI_CARTDIR] = OppositeDir(dir);
            }
            else
               GBMinecarts[MCI_CARTDIR] = newdir;

            TurnLinkWithCart(dir, GBMinecarts[MCI_CARTDIR]);
         }

         GBMinecarts[MCI_CARTX] += DirX(GBMinecarts[MCI_CARTDIR]);
         GBMinecarts[MCI_CARTY] += DirY(GBMinecarts[MCI_CARTDIR]);

         --GBMinecarts[MCI_CARTTEMPSTEP];
      }

      if (DAMAGE_MINECART_COLLISION) {
         lweapon hitbox = CreateLWeaponAt(LW_MINECART_DAMAGE, GBMinecarts[MCI_CARTX], GBMinecarts[MCI_CARTY]);
         hitbox->Damage = DAMAGE_MINECART_COLLISION;
         hitbox->DrawXOffset = 1000;
         hitbox->Weapon = LW_MINECART_DAMAGE_DEFENSE;
         hitbox->Timeout = 2;
      }

      return false;
   }
   // Goofy function that turns Link by the difference of the cart's old and new directions
   void TurnLinkWithCart(int oldDir, int newDir) {
      if (!MINECART_TURN_LINK_WITH_CART)
         return;
      if (Hero->Action != LA_NONE || Hero->InputUp || Hero->InputDown || Hero->InputLeft || Hero->InputRight)
         return;

      int sd_old, sd_new;
      switch (oldDir) {
         case DIR_UP: sd_old = 0; break;
         case DIR_RIGHT: sd_old = 1; break;
         case DIR_DOWN: sd_old = 2; break;
         case DIR_LEFT: sd_old = 3; break;
      }
      switch (newDir) {
         case DIR_UP: sd_new = 0; break;
         case DIR_RIGHT: sd_new = 1; break;
         case DIR_DOWN: sd_new = 2; break;
         case DIR_LEFT: sd_new = 3; break;
      }
      int turns = ((sd_new - sd_old) + 4) % 4;
      for (int i = 0; i < turns; ++i) {
         switch (Hero->Dir) {
            case DIR_UP: Hero->Dir = DIR_RIGHT; break;
            case DIR_DOWN: Hero->Dir = DIR_LEFT; break;
            case DIR_LEFT: Hero->Dir = DIR_UP; break;
            case DIR_RIGHT: Hero->Dir = DIR_DOWN; break;
         }
      }
   }
   // Scans over all the screen's FFCs to see if there's a cart at a position
   bool BlockedByCart(int cartScript, int x, int y) {
      int pos = ComboAt(x, y);
      for (int i = 1; i <= MAX_FFC; ++i) {
         ffc f = Screen->LoadFFC(i);
         if (f->Script == cartScript && ComboAt(f->X + 8, f->Y + 8) == pos)
            return true;
      }
      return false;
   }
   // Try to prevent Link from scrolling off the screen
   void PreventScrolling() {
      if (Hero->Y <= 2 && Hero->InputUp)
         Hero->InputUp = false;
      if (Hero->Y >= 158 && Hero->InputDown)
         Hero->InputDown = false;
      if (Hero->X <= 2 && Hero->InputLeft)
         Hero->InputLeft = false;
      if (Hero->X >= 238 && Hero->InputRight)
         Hero->InputRight = false;
   }
   // Sets Link's sprite when in the minecart
   void SetSpecialLinkSprite() {
      if (MINECART_USE_SPECIAL_RIDING_SPRITES && (Hero->Action == LA_NONE || Hero->Action == LA_WALKING))
         TempLinkState_SetLinkTileOverride(Game->ComboTile(GBMinecarts[MCI_CARTCOMBO] + 12 + Hero->Dir), 2);
   }
   // Gets information about track combos from an xy position
   void GetTrackData(int trackScript, int[] track, int x, int y) {
      int pos = ComboAt(x + 8, y + 8);
      mapdata l1 = Game->LoadTempScreen(1);
      mapdata l2 = Game->LoadTempScreen(2);
      bool found;
      // Check each layer 0-2 for a track
      combodata cd = Game->LoadComboData(Screen->ComboD[pos]);
      if (cd->Script == trackScript)
         found = true;
      if (!found) {
         cd = Game->LoadComboData(l1->ComboD[pos]);
         if (cd->Script == trackScript)
            found = true;
      }
      if (!found) {
         cd = Game->LoadComboData(l2->ComboD[pos]);
         if (cd->Script == trackScript)
            found = true;
      }
      // If found, set the return values
      if (found) {
         track[0] = cd->InitD[0];
         track[1] = cd->InitD[1];
         track[2] = cd->InitD[2];
         switch (track[0]) {
            case MTT_LANDINGPAD: track[3] = 0; break;
            case MTT_VERTICAL: track[3] = 0011b; break;
            case MTT_HORIZONTAL: track[3] = 1100b; break;
            case MTT_RIGHTDOWN: track[3] = 1010b; break;
            case MTT_LEFTDOWN: track[3] = 0110b; break;
            case MTT_RIGHTUP: track[3] = 1001b; break;
            case MTT_LEFTUP: track[3] = 0101b; break;
            case MTT_UPT: track[3] = 1101b; break;
            case MTT_DOWNT: track[3] = 1110b; break;
            case MTT_LEFTT: track[3] = 0111b; break;
            case MTT_RIGHTT: track[3] = 1011b; break;
            case MTT_4WAY: track[3] = 1111b; break;
         }
      }
      else {
         // Default to -1 for a non track combo
         track[0] = -1;
         track[1] = 0;
         track[2] = -1;
         track[3] = 1111b;
      }
   }
   // Tries to spawn a cart FFC where a stationary cart should be, optionally have Link jump out of it
   void SpawnCart(int cartScript, int id, int x, int y, int jumpOut = 0) {
      int ffcSlot = GetMinecartVar(id, MCII_ORIGINALFFC);

      ffc f;
      // If it's already on the screen
      if (GetMinecartVar(id, MCII_ORIGINALMAP) == Game->CurMap && GetMinecartVar(id, MCII_ORIGINALSCREEN) == Game->CurScreen) {
         f = Screen->LoadFFC(ffcSlot);
         if (f->Data && f->Script == cartScript && f->X == GetMinecartVar(id, MCII_ORIGINALX) && f->Y == GetMinecartVar(id, MCII_ORIGINALY)) {
            return;
         }
      }

      // Check if we're reetering the cart's home screen and don't spawn until jumping out
      if (!(GBMinecarts[MCI_INMINECART] && id == GBMinecarts[MCI_CURRENTID]) || jumpOut) {
         // Spawn a new minecart
         int slot = RunFFCScript(cartScript, {GetMinecartVar(id, MCII_SPEED), GetMinecartVar(id, MCII_NORESET), id + 1, jumpOut});
         if (slot > 0) {
            f = Screen->LoadFFC(slot);
            f->Data = GetMinecartVar(id, MCII_COMBO) + GetMinecartVar(id, MCII_DIR);
            f->CSet = GetMinecartVar(id, MCII_CSET);
            f->X = GetMinecartVar(id, MCII_X);
            f->Y = GetMinecartVar(id, MCII_Y);
            f->Flags[FFCF_PRELOAD] = true;
         }
      }
   }
   // Spawn all carts when entering a new screen
   void SpawnCarts(int cartScript) {
      for (int i = 0; i < GBMinecarts[MCI_ACTIVEMINECARTS]; ++i) {
         if (GetMinecartVar(i, MCII_MAP) == Game->CurMap && GetMinecartVar(i, MCII_SCREEN) == Game->CurScreen) {
            SpawnCart(cartScript, i, GetMinecartVar(i, MCII_X), GetMinecartVar(i, MCII_Y));
         }
      }
   }
}

generic script ChestRupeeOverflow {
    CONFIG STRING_TOO_MUCH_MONEY = 1599;

    void run() {
        this->EventListen[GENSCR_EVENT_COLLECT_ITEM] = true;
        this->EventListen[GENSCR_EVENT_POST_COLLECT_ITEM] = true;

        bool pendingReset = false;
        int itemId = -1;
        int origAmount = 0;
        int origFlags = 0;
        int chestPos = -1;
        int chestLayer = -1;

        loop() {
            GenericScriptEvent event = WaitEvent();

            if (event == GENSCR_EVENT_COLLECT_ITEM) {
                itemId = Game->EventData[GENEV_ITEMCOL_ID];
                itemdata idata = Game->LoadItemData(itemId);

                if (idata->Counter == CR_MONEY && Game->Counter[CR_MONEY] + Game->DCounter[CR_MONEY] + idata->Amount > Game->MCounter[CR_MONEY]) {
                    chestPos = getFacingComboPos();
                    chestLayer = getOpenedChestLayer(chestPos);

                    if (chestLayer >= 0) {
                        origAmount = idata->Amount;
                        origFlags = idata->PickupStringFlags;

                        idata->Amount = 0;
                        idata->PickupStringFlags |= IPSTR_ALWAYS;
                        pendingReset = true;
                    }
                }
            }
            else if (event == GENSCR_EVENT_POST_COLLECT_ITEM && pendingReset) {
                itemdata idata = Game->LoadItemData(itemId);
                idata->Amount = origAmount;
                idata->PickupStringFlags = origFlags;

                Screen->Message(STRING_TOO_MUCH_MONEY);

                mapdata md = Game->LoadTempScreen(chestLayer);
                int closedCombo = md->ComboD[chestPos] - 1;

                md->ComboD[chestPos] = closedCombo;
                Screen->State[ST_CHEST] = false;
                Screen->State[ST_SPECIALITEM] = false;

                combodata cd = Game->LoadComboData(closedCombo);

                for (int i = 0; i < SizeOfArray(cd->Triggers); ++i)
                    if (cd->Triggers[i]->ExState >= 0)
                        Screen->ExState[cd->Triggers[i]->ExState] = false;

                pendingReset = false;
            }
        }
    }

    int getFacingComboPos() {
        int x = Hero->X + 8;
        int y = Hero->Y + 8;

        if (Hero->Dir == DIR_UP) y -= 12;
        else if (Hero->Dir == DIR_DOWN) y += 12;
        else if (Hero->Dir == DIR_LEFT) x -= 12;
        else if (Hero->Dir == DIR_RIGHT) x += 12;

        return ComboAt(x, y);
    }

    int getOpenedChestLayer(int pos) {
        if (pos < 0) return -1;

        for (int layer = 0; layer <= 2; ++layer) {
            mapdata md = Game->LoadTempScreen(layer);
            int cur = md->ComboD[pos];

            if (cur > 0 && !isChestType(md->ComboT[pos]) && isChestType(Game->LoadComboData(cur - 1)->Type))
               return layer;
        }
        return -1;
    }

    bool isChestType(int type) {
        return type >= CT_CHEST && type <= CT_BOSSCHEST2;
    }
}